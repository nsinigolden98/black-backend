# BLACK backend rollout and rollback plan

## Stage A — backend verification

- Compile, format and test on the pinned Rust toolchain.
- Apply all migrations to a clean PostgreSQL 17 database.
- Exercise auth, email, refresh replay, media, push, WebSocket, moderation and all API routes.
- Verify every one of the 28 source RPCs and all direct table/realtime usages against the new contract.

## Stage B — data rehearsal

- Inspect live Supabase catalog read-only.
- Generate a migration importer from exact live columns and function behaviour.
- Copy media to the new object store and verify checksums.
- Restore/import a consistent snapshot into staging and reconcile all records.
- Test existing user password login with bcrypt-to-Argon2 upgrade.

## Stage C — frontend adapter

- Keep current frontend files unchanged until backend verification and data rehearsal pass.
- Add API client/auth token storage, refresh retry, signed media upload/access, and realtime WebSocket adapters in a separate reviewed patch.
- Run feature-by-feature acceptance tests against the old app and new staging API.

## Stage D — production cutover

- Take final encrypted backups of Supabase database and Storage inventory.
- Enable maintenance/read-only mode if needed, apply final delta, reconcile, and switch API configuration.
- Monitor auth success, error rate, DB pool, queue lag, media access, push delivery, WebSocket connections and user reports.
- If critical checks fail, switch frontend configuration back to the existing Supabase services and restore from the tested backup as required.

No cutover, live schema mutation, data deletion or frontend modification has been performed by this backend build.
