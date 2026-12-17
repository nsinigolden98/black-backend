# Local testing runbook

The generation environment did not have Cargo, rustc, psql or Docker. These are required verification steps, not tests already passed.

1. Install Rust stable (1.85+), Docker and Docker Compose.
2. Copy `.env.example` to `.env`; create long random `JWT_ACCESS_SECRET`, `OTP_PEPPER`, `BOOTSTRAP_OWNER_SECRET`.
3. Start local PostgreSQL and Redis with `docker compose up -d`.
4. Set local `DATABASE_URL` to `postgres://black_app:local_only_change_me@localhost:5432/black`.
5. Run `cargo fmt --check`, `cargo check`, `cargo test` and fix every failure.
6. Run `cargo run`; verify `/health` and `/ready`.
7. Configure Resend and R2 test credentials. Register a test account, receive email, verify, login, refresh, replay the old refresh token, logout, reset password and verify session revocation.
8. Upload a test object using the returned PUT URL, call complete, retrieve signed access, test expiry and test account deletion.
9. Configure Firebase test credentials and validate notification preference gating, FCM delivery, invalid device removal and retry behaviour.
10. Test message persistence, WebSocket reconnect, notification triggers, private-profile authorization, blocked/muted users, group membership and feed visibility.
11. Back up the test database, restore it to a fresh database and re-run tests.

Never use the live Supabase database for local tests. Never paste production credentials into source control or chat.
