use axum::{Router,Json,extract::State,routing::get};use crate::{state::AppState,common::errors::AppError};
async fn announcement(State(s):State<AppState>)->Result<Json<serde_json::Value>,AppError>{let r=sqlx::query_scalar::<_,serde_json::Value>("SELECT value FROM platform_settings WHERE key='public_announcement'").fetch_optional(&s.db).await?;Ok(Json(r.unwrap_or_else(||serde_json::json!({"enabled":false,"message":null}))))}
pub fn router()->Router<AppState>{Router::new().route("/announcement",get(announcement))}
