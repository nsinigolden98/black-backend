pub mod ranking;pub mod candidate_generation;pub mod eligibility;pub mod diversity;
use axum::{Router,Json,extract::State,http::HeaderMap,routing::get};use uuid::Uuid;use crate::{state::AppState,common::{auth::require_user,errors::AppError}};
async fn home(State(s):State<AppState>,h:HeaderMap)->Result<Json<serde_json::Value>,AppError>{
 let u=require_user(&s,&h).await?;
 let sql=format!(r#"WITH candidates AS (
 SELECT p.id,p.user_id,p.content,p.category,p.created_at,p.quoted_post_id,
  pr.username,pr.display_name,pr.avatar_url,pr.avatar_path,pr.is_verified,
  COALESCE((SELECT json_agg(json_build_object('user_id',l.user_id)) FROM likes l WHERE l.post_id=p.id),'[]'::json) likes,
  COALESCE((SELECT json_agg(json_build_object('id',cm.id)) FROM comments cm WHERE cm.post_id=p.id AND cm.status='published'),'[]'::json) comments,
  COALESCE((SELECT json_agg(json_build_object('id',pm.id,'storage_path',pm.storage_path,'media_type',pm.media_type)) FROM post_media pm WHERE pm.post_id=p.id),'[]'::json) post_media,
  CASE WHEN f.following_id IS NOT NULL THEN 1.0 ELSE 0.0 END relationship,
  COALESCE((SELECT avg(ui.affinity)::float8 FROM post_topics pt JOIN user_interest_profiles ui ON ui.topic_id=pt.topic_id AND ui.user_id=$1 WHERE pt.post_id=p.id),0.0)::float8 topic_affinity,
  LEAST(1.0,exp(-GREATEST(0,extract(epoch FROM(now()-p.created_at))/86400)/3.0))::float8 freshness,
  LEAST(1.0,((SELECT count(*)::float8 FROM likes l WHERE l.post_id=p.id)*0.04+(SELECT count(*)::float8 FROM comments c WHERE c.post_id=p.id AND c.status='published')*0.08))::float8 engagement,
  LEAST(1.0,(SELECT count(*)::float8 FROM user_post_feedback fb WHERE fb.user_id=$1 AND fb.post_id=p.id AND fb.feedback_type IN ('hide','not_interested') AND fb.created_at>now()-interval '90 days'))::float8 negative_feedback,
  LEAST(1.0,(SELECT count(*)::float8 FROM black_feed_impressions i WHERE i.user_id=$1 AND i.post_id=p.id AND i.impression_day>current_date-7)*0.15)::float8 impression_fatigue
 FROM posts p JOIN profiles pr ON pr.id=p.user_id
 LEFT JOIN follows f ON f.follower_id=$1 AND f.following_id=p.user_id
 WHERE p.status='published' AND p.moderation_status='clear' AND p.deleted_at IS NULL
  AND (p.visibility='public' OR (p.visibility='followers' AND f.following_id IS NOT NULL) OR (p.visibility='community' AND EXISTS(SELECT 1 FROM community_posts cp JOIN community_members cm ON cm.community_id=cp.community_id WHERE cp.post_id=p.id AND cm.user_id=$1)))
  AND (NOT pr.is_private OR f.following_id IS NOT NULL)
  AND p.user_id<>$1
  AND NOT EXISTS(SELECT 1 FROM blocks b WHERE (b.blocker_id=$1 AND b.blocked_id=p.user_id) OR (b.blocker_id=p.user_id AND b.blocked_id=$1))
  AND NOT EXISTS(SELECT 1 FROM muted_users m WHERE m.muter_id=$1 AND m.muted_id=p.user_id)
  AND NOT EXISTS(SELECT 1 FROM black_feed_impressions i WHERE i.user_id=$1 AND i.post_id=p.id AND i.impression_day=current_date)
  AND NOT EXISTS(SELECT 1 FROM user_post_feedback fb WHERE fb.user_id=$1 AND fb.post_id=p.id AND fb.feedback_type IN ('hide','not_interested') AND fb.created_at>now()-interval '30 days')
 ORDER BY p.created_at DESC LIMIT {}
), scored AS (
 SELECT c.*,(0.30*GREATEST(0.0,LEAST(1.0,c.topic_affinity))+0.22*c.relationship+0.20*c.freshness+0.18*c.engagement-0.06*c.negative_feedback-0.04*c.impression_fatigue)::float8 score FROM candidates c
), ranked AS (
 SELECT scored.*,row_number() OVER(PARTITION BY user_id ORDER BY score DESC,created_at DESC,id DESC) author_rank FROM scored
)
SELECT * FROM ranked WHERE author_rank<={} ORDER BY score DESC,created_at DESC,id DESC LIMIT 50"#,candidate_generation::MAX_CANDIDATES,diversity::MAX_POSTS_PER_AUTHOR);
 let rows=sqlx::query(&sql).bind(u).fetch_all(&s.db).await?;
 use sqlx::Row;let ids:Vec<Uuid>=rows.iter().map(|r|r.get("id")).collect();if !ids.is_empty(){sqlx::query("INSERT INTO black_feed_impressions(user_id,post_id) SELECT $1,post_id FROM unnest($2::uuid[]) AS t(post_id) ON CONFLICT(user_id,post_id,impression_day) DO NOTHING").bind(u).bind(&ids).execute(&s.db).await?;}let mut out=Vec::new();
 for r in rows{let id:Uuid=r.get("id");out.push(serde_json::json!({"id":id,"user_id":r.get::<Uuid,_>("user_id"),"content":r.get::<String,_>("content"),"category":r.get::<Option<String>,_>("category"),"quoted_post_id":r.get::<Option<Uuid>,_>("quoted_post_id"),"profiles":{"id":r.get::<Uuid,_>("user_id"),"username":r.get::<Option<String>,_>("username"),"display_name":r.get::<String,_>("display_name"),"avatar_url":r.get::<Option<String>,_>("avatar_url"),"avatar_path":r.get::<Option<String>,_>("avatar_path"),"is_verified":r.get::<bool,_>("is_verified")},"likes":r.get::<serde_json::Value,_>("likes"),"comments":r.get::<serde_json::Value,_>("comments"),"post_media":r.get::<serde_json::Value,_>("post_media"),"created_at":r.get::<chrono::DateTime<chrono::Utc>,_>("created_at"),"score":r.get::<f64,_>("score")}));}
 Ok(Json(serde_json::Value::Array(out)))
}

#[derive(serde::Deserialize)]struct Impression{post_id:Uuid,dwell_ms:Option<i32>}
async fn impression(State(s):State<AppState>,h:HeaderMap,Json(x):Json<Impression>)->Result<Json<serde_json::Value>,AppError>{let u=require_user(&s,&h).await?;let dwell=x.dwell_ms.unwrap_or(0).clamp(0,600000);let r=sqlx::query("INSERT INTO black_feed_impressions(user_id,post_id,dwell_ms) SELECT $1,p.id,$3 FROM posts p WHERE p.id=$2 AND p.status='published' AND p.deleted_at IS NULL AND (p.visibility='public' OR EXISTS(SELECT 1 FROM follows f WHERE f.follower_id=$1 AND f.following_id=p.user_id)) ON CONFLICT(user_id,post_id,impression_day) DO UPDATE SET dwell_ms=GREATEST(black_feed_impressions.dwell_ms,EXCLUDED.dwell_ms)").bind(u).bind(x.post_id).bind(dwell).execute(&s.db).await?;if r.rows_affected()==0{return Err(AppError::NotFound)}if dwell>0{sqlx::query("INSERT INTO user_post_feedback(user_id,post_id,feedback_type,dwell_ms) VALUES($1,$2,'dwell',$3)").bind(u).bind(x.post_id).bind(dwell).execute(&s.db).await?;}Ok(Json(serde_json::json!({"recorded":true,"dwell_ms":dwell})))}

#[derive(serde::Deserialize)]struct Feedback{post_id:Uuid,feedback_type:String}
async fn feedback(State(s):State<AppState>,h:HeaderMap,Json(x):Json<Feedback>)->Result<Json<serde_json::Value>,AppError>{let u=require_user(&s,&h).await?;if !["hide","not_interested"].contains(&x.feedback_type.as_str()){return Err(AppError::BadRequest("Unsupported feed feedback.".into()))}let exists:bool=sqlx::query_scalar("SELECT EXISTS(SELECT 1 FROM posts WHERE id=$1 AND status='published' AND deleted_at IS NULL)").bind(x.post_id).fetch_one(&s.db).await?;if !exists{return Err(AppError::NotFound)}sqlx::query("INSERT INTO user_post_feedback(user_id,post_id,feedback_type) VALUES($1,$2,$3)").bind(u).bind(x.post_id).bind(&x.feedback_type).execute(&s.db).await?;sqlx::query("INSERT INTO user_interest_profiles(user_id,topic_id,affinity,confidence) SELECT $1,topic_id,-0.1,0.1 FROM post_topics WHERE post_id=$2 ON CONFLICT(user_id,topic_id) DO UPDATE SET affinity=GREATEST(-1,user_interest_profiles.affinity-0.1),confidence=LEAST(1,user_interest_profiles.confidence+0.05),updated_at=now()").bind(u).bind(x.post_id).execute(&s.db).await?;Ok(Json(serde_json::json!({"saved":true})))}
pub fn router()->Router<AppState>{Router::new().route("/",get(home)).route("/impressions",axum::routing::post(impression)).route("/feedback",axum::routing::post(feedback))}
