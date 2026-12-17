# Supabase-to-PostgreSQL migration — required before cutover

The backend code is separate from the current Supabase app. No live Supabase database, storage bucket, frontend or production data has been changed in this build.

## Why data migration is not executed by this package yet

The supplied ZIP contains the frontend and only five SQL migration files. The frontend references 37 literal `.from(...)`/storage names (36 database tables plus the `black-media` bucket) and 28 RPC names, but the ZIP does not include the live catalog, all function definitions, all policies, or all deployed Edge Function versions. The live Supabase project may have additional migrations, manual dashboard changes, triggers, policies and production rows. Automatically copying data before inspecting those exact definitions risks losing records or changing access semantics.

## Compatibility included

- New user IDs are UUIDs, so source `auth.users.id` values can be preserved.
- The password verifier accepts Supabase-compatible bcrypt hashes (`$2a$`, `$2b$`, `$2y$`) during migration. On a successful login, it upgrades the hash to Argon2id. This avoids forcing every existing user to reset their password, provided the source `encrypted_password` format is confirmed as bcrypt.
- The profile schema uses the same user UUID as the account.
- Media is migrated to the new S3-compatible bucket; database rows store object keys, not binary data.

## Safe migration sequence

1. Run `scripts/inspect_supabase.sql` in the Supabase SQL Editor. It is read-only and inventories live columns, RPC definitions, triggers, policies, buckets and account counts.
2. Export a consistent database snapshot with `pg_dump` from the Supabase connection. Keep it encrypted and access-restricted. Do not include Supabase service-role secrets in the export.
3. Export Storage object inventory and copy every object from `black-media` to the new bucket while preserving a deterministic mapping from old object path to new object key. Verify object counts, byte sizes and checksums.
4. Import users first, preserving UUIDs, verified-email timestamps and compatible bcrypt password hashes. Then import profiles, preferences, social graph, posts/media references, interactions, communities, messages, notifications, opportunities, moderation, Storybook, status stories, release/review and analytics records in foreign-key order.
5. Convert push device tokens to encrypted storage and verify token ownership. Do not copy plaintext provider secrets.
6. Reconcile per-table row counts, foreign-key orphans, storage object counts/checksums, user ownership and representative account timelines.
7. Run staging tests against a restored copy. Keep Supabase unchanged and continue dual observation until the owner approves a maintenance window and rollback plan.
8. Only after approval, switch the frontend API base URL/auth/storage adapters. Keep a tested rollback path to the existing Supabase app.

A concrete importer must be generated against the read-only live catalog output and actual `pg_dump`; it should not guess source columns or RPC side effects. That importer is intentionally not represented as completed in this package.
