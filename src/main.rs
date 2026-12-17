mod config;
mod database;
mod state;
mod common;
mod middleware;
mod modules;
mod workers;

use anyhow::Context;
use axum::{routing::get, Router};
use std::{net::SocketAddr, time::Duration};
use tower_http::{compression::CompressionLayer, cors::{Any, CorsLayer}, limit::RequestBodyLimitLayer, trace::TraceLayer, set_header::SetResponseHeaderLayer};
use tracing_subscriber::{layer::SubscriberExt, util::SubscriberInitExt};

#[tokio::main]
async fn main() -> anyhow::Result<()> {
    dotenvy::dotenv().ok();
    tracing_subscriber::registry()
        .with(tracing_subscriber::EnvFilter::try_from_default_env().unwrap_or_else(|_| "black_backend=info,tower_http=info".into()))
        .with(tracing_subscriber::fmt::layer().json())
        .init();

    let cfg = config::Config::from_env().context("invalid configuration")?;
    let db = database::connection::connect(&cfg).await.context("database connection failed")?;
    sqlx::migrate!().run(&db).await.context("database migrations failed")?;

    let redis = state::connect_redis(&cfg).await?;
    let app_state = state::AppState { db, redis, config: cfg.clone() };
    tokio::spawn(workers::email::run(app_state.clone()));
    tokio::spawn(workers::notifications::run(app_state.clone()));
    tokio::spawn(workers::cleanup::run(app_state.clone()));

    let cors = if cfg.cors_allowed_origins.iter().any(|v| v == "*") {
        CorsLayer::new().allow_origin(Any).allow_methods(Any).allow_headers(Any)
    } else {
        let origins: Vec<axum::http::HeaderValue> = cfg.cors_allowed_origins.iter().filter_map(|s| s.parse().ok()).collect();
        CorsLayer::new().allow_origin(origins).allow_methods(Any).allow_headers(Any)
    };

    let app = Router::new()
        .route("/health", get(handlers_health))
        .route("/ready", get(handlers_ready))
        .nest("/v1", modules::router())
        .with_state(app_state)
        .layer(RequestBodyLimitLayer::new(16 * 1024 * 1024))
        .layer(CompressionLayer::new())
        .layer(cors)
        .layer(TraceLayer::new_for_http())
        .layer(SetResponseHeaderLayer::if_not_present("X-Content-Type-Options".parse().unwrap(), "nosniff".parse().unwrap()))
        .layer(SetResponseHeaderLayer::if_not_present("X-Frame-Options".parse().unwrap(), "DENY".parse().unwrap()))
        .layer(SetResponseHeaderLayer::if_not_present("Referrer-Policy".parse().unwrap(), "strict-origin-when-cross-origin".parse().unwrap()));

    let addr: SocketAddr = format!("{}:{}", cfg.host, cfg.port).parse()?;
    let listener = tokio::net::TcpListener::bind(addr).await?;
    tracing::info!(%addr, "BLACK API listening");
    axum::serve(listener, app).await?;
    Ok(())
}

async fn handlers_health() -> axum::Json<serde_json::Value> {
    axum::Json(serde_json::json!({"status":"ok","service":"black-api"}))
}

async fn handlers_ready(axum::extract::State(state): axum::extract::State<state::AppState>) -> Result<axum::Json<serde_json::Value>, common::errors::AppError> {
    sqlx::query_scalar::<_, i32>("SELECT 1").fetch_one(&state.db).await?;
    Ok(axum::Json(serde_json::json!({"status":"ready","database":"ok","redis":state.redis.is_some()})))
}
