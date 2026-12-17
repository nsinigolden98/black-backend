use sqlx::{postgres::PgPoolOptions, PgPool};
use crate::config::Config;
pub async fn connect(cfg: &Config) -> Result<PgPool, sqlx::Error> {
    PgPoolOptions::new().max_connections(cfg.database_max_connections)
        .min_connections(cfg.database_min_connections).acquire_timeout(std::time::Duration::from_secs(10))
        .connect(&cfg.database_url).await
}
