use axum::http::HeaderMap;use crate::{state::AppState,common::{auth::require_user,errors::AppError}};
#[derive(Clone,Debug)]pub struct AuthenticatedUser{pub user_id:uuid::Uuid}
pub async fn authenticate(state:&AppState,headers:&HeaderMap)->Result<AuthenticatedUser,AppError>{Ok(AuthenticatedUser{user_id:require_user(state,headers).await?})}
