# BLACK backend build status — 17 December 2026

## Work completed in this pass

The previous auth-only placeholders were replaced with real source code for registration, verification OTP, password login, reset, refresh rotation/reuse detection, logout, encrypted email outbox delivery, Resend templates, S3/R2 upload intents and signed access, FCM push delivery, WebSocket notifications/messages, feed query, and a first set of feature endpoints. The schema now has seven ordered migrations, including frontend-observed columns, token-history and rate-limit tables, notification triggers and indexes.

## Still not verified

- No Rust toolchain, PostgreSQL client/server, or Docker runtime was available in the generation environment. No compile, test, migration-apply or integration-test result is claimed.
- The frontend archive has 28 RPC names. The source archive includes SQL definitions for only some of them. Existing handlers cover a subset; all remaining admin and analytics RPC behaviour still needs full replacement.
- The source has direct queries and realtime subscription expectations that need endpoint-by-endpoint contract mapping before frontend cutover. The API is not yet a drop-in frontend replacement.
- Push provider service-account flow, S3-compatible SDK compatibility, mail delivery, refresh reuse detection, PostgreSQL LISTEN/NOTIFY, and all migrations need integration tests.
- Data migration from Supabase Auth, Storage and PostgreSQL is not performed. No live Supabase action has been taken.
- Privacy policy and moderation rules require product-owner review; no E2E encryption is implemented for direct messages.

## Required next verification gates

1. Install Rust 1.85+ and run `cargo fmt --check`, `cargo check`, and `cargo test`; fix every compiler/test failure.
2. Apply migrations to a clean PostgreSQL 17 database, inspect schema and constraints, and run API integration tests.
3. Exercise OTP delivery, expiration, resend, wrong attempts, account enumeration, refresh rotation, replay detection, logout and password reset.
4. Test upload content limits, signed URL expiry, owner/public access, object deletion and orphan cleanup against a real test bucket.
5. Test FCM delivery, invalid-token disablement, queue retries and user preferences with a Firebase test project.
6. Verify every table, RPC, Edge Function and realtime subscription in the original frontend against the new API contract.
7. Build a staging data export/import and reconciliation process; compare row counts, media paths, ownership and referential integrity before any cutover.
8. Load-test feed, search, messaging, notifications and connection pools; complete backup/restore and rollback drills.

**Status:** implementation work is materially expanded, but it is not yet compile-verified, fully feature-equivalent, or approved for production cutover.
