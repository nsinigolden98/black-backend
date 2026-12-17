use redis::aio::ConnectionManager;
use sqlx::PgPool;
use crate::config::Config;
#[derive(Clone)]
pub struct AppState { pub db: PgPool, pub redis: Option<ConnectionManager>, pub config: Config }
pub async fn connect_redis(cfg: &Config) -> anyhow::Result<Option<ConnectionManager>> {
    match &cfg.redis_url {
        Some(url) => match redis::Client::open(url.as_str())?.get_connection_manager().await {
            Ok(conn) => Ok(Some(conn)),
            Err(e) if cfg.redis_required => Err(e.into()),
            Err(e) => { tracing::warn!(error=%e, "Redis unavailable; continuing without cache"); Ok(None) }
        },
        None if cfg.redis_required => anyhow::bail!("REDIS_REQUIRED=true but REDIS_URL is missing"),
        None => Ok(None),
    }
}
