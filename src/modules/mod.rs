use axum::{routing::get, Router};
use crate::state::AppState;
pub mod auth; pub mod documents; pub mod public; pub mod download; pub mod bookmarks; pub mod realtime; pub mod status_stories; pub mod users; pub mod profiles; pub mod posts; pub mod comments; pub mod likes; pub mod follows; pub mod feed; pub mod communities; pub mod messages; pub mod notifications; pub mod storybook; pub mod opportunities; pub mod media; pub mod search; pub mod admin;
pub fn router() -> Router<AppState> {
 Router::new()
  .route("/", get(|| async { axum::Json(serde_json::json!({"service":"BLACK API","api_version":"v1"})) })).nest("/public", public::router())
  .nest("/auth", auth::router()).nest("/documents", documents::router()).nest("/download", download::router()).nest("/bookmarks", bookmarks::router()).nest("/realtime", realtime::router()).nest("/status-stories", status_stories::router())
  .nest("/users", users::router()).nest("/profiles", profiles::router())
  .nest("/posts", posts::router()).nest("/comments", comments::router())
  .nest("/likes", likes::router()).nest("/follows", follows::router())
  .nest("/feed", feed::router()).nest("/communities", communities::router())
  .nest("/messages", messages::router()).nest("/notifications", notifications::router())
  .nest("/storybook", storybook::router()).nest("/opportunities", opportunities::router())
  .nest("/media", media::router()).nest("/search", search::router()).nest("/admin", admin::router())
}
