# BLACK Backend — Rust + PostgreSQL

A standalone backend implementation intended to replace the Supabase services currently used by BLACK. The existing frontend is not modified by this repository. It is a separate API service and database; do not point it at the live Supabase database.

## Implemented in this repository

- Axum/Tokio HTTP API, SQLx PostgreSQL pool and versioned migrations.
- Account registration, email verification OTP, login, password reset, logout, access JWTs and rotating opaque refresh tokens.
- OTPs are CSPRNG-generated, purpose/email-bound, pepper-hashed, single-use, expiry/attempt-limited and encrypted while queued for delivery. Passwords use Argon2id; legacy Supabase bcrypt hashes can be verified and upgraded on successful login. Refresh-token reuse is tracked and revokes the session family.
- Transactional email outbox, retrying worker, Resend API adapter and branded verification/reset templates.
- Authenticated routes for profiles, preferences, posts, comments, likes, follows/follow requests, bookmarks, blocks/mutes, feed, search, communities, group/direct messages, notifications, push device registration, PDF text extraction, Storybook books/chapters/stories/progress/saved books, status stories, opportunities, media upload/access, download/reviews, reports, and initial admin operations.
- S3-compatible multipart-free presigned PUT/GET flow (Cloudflare R2-compatible endpoint), upload intent validation and completion checks.
- Firebase Cloud Messaging worker, encrypted device tokens and notification preferences.
- PostgreSQL LISTEN/NOTIFY WebSocket delivery for notification and message events.
- SQL feed candidate eligibility and initial ranking score, Redis-backed atomic auth rate limits with PostgreSQL fallback, and bounded page sizes.
- Separate migrations, local Docker Compose, container build, environment template and operational/security documentation.

## Critical verification status

This environment does **not** contain `cargo`, `rustc`, `psql` or Docker. Therefore I could not run `cargo check`, `cargo test`, apply the migrations to PostgreSQL, or execute end-to-end tests here. The code has been expanded substantially, but this package must not be described as compile-verified or safe for production cutover until those checks pass in a Rust/PostgreSQL environment. Some less-used admin/reporting operations and feature-specific behaviours still need contract-by-contract verification against the live Supabase catalog and the complete frontend call inventory. The supplied archive contains only five SQL migrations; it does not include the definitions for all RPCs referenced by the frontend. Their exact historic semantics cannot be guaranteed from call sites alone.

## Local setup

1. Install stable Rust with `rustup` and Docker Desktop/Engine.
2. Copy `.env.example` to `.env`. Generate independent random values for `JWT_ACCESS_SECRET` and `OTP_PEPPER` (each at least 32 characters). Set `BOOTSTRAP_OWNER_EMAIL` to the exact verified first-owner email; the optional bootstrap secret is an additional lock, not required when the email allowlist is set.
3. Add Resend API key and verified sender domain. Configure the S3-compatible bucket and credentials. Add Firebase service-account values to enable push delivery.
4. Start PostgreSQL and Redis: `docker compose up -d`.
5. Set `DATABASE_URL=postgres://black_app:local_only_change_me@localhost:5432/black` in local `.env`.
6. Run `cargo fmt --all`, then `cargo fmt --all -- --check`, `cargo check`, and `cargo test`.
7. Run `cargo run`; SQLx applies the migrations on startup. Open `/health` and `/ready`.

## Main endpoints

All API endpoints are under `/v1`. The exact current route list and request examples are in `docs/API_CONTRACT.md`. Auth endpoints are under `/v1/auth`. Use `Authorization: Bearer <access_token>` for protected routes. Refresh tokens are opaque strings and must be stored securely by the client; never send them to logs or analytics.

## Deployment boundary

Render hosts the Rust API and managed PostgreSQL. Cloudflare R2 (or another S3-compatible provider) stores media. Resend delivers account emails. Firebase Cloud Messaging sends push notifications. Configure secrets in Render environment variables, never in GitHub or frontend builds. Render plan, region, networking, backup and service configuration must be checked at deployment time.

## Migration safety

This schema is a new standalone PostgreSQL schema. Do not run the supplied Supabase reset script against the new database. Do not modify the live Supabase project or switch the frontend until a read-only live-schema export, complete data migration plan, staging test, restore drill and explicit cutover approval have been completed.
