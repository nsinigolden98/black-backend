use sqlx::{Postgres, Transaction};
pub async fn begin(pool: &sqlx::PgPool) -> Result<Transaction<'_, Postgres>, sqlx::Error> { pool.begin().await }
