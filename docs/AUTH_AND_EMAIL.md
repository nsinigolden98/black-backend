# Authentication and email delivery

## Implemented endpoints

- `POST /v1/auth/register` — `{email,password,username?,display_name?}`; creates account/profile/preferences and queues verification email.
- `POST /v1/auth/verify-email` — `{email,code}`; consumes a single-use code and returns access + opaque refresh tokens.
- `POST /v1/auth/login` — `{email,password}`; verified active accounts only.
- `POST /v1/auth/refresh` — `{refresh_token}`; rotates the opaque refresh token. Reuse of a known previous token revokes all sessions for that user and records a security event.
- `POST /v1/auth/logout` — `{refresh_token}`; revokes that session.
- `POST /v1/auth/forgot-password` — `{email}`; queues reset email with a non-enumerating response.
- `POST /v1/auth/reset-password` — `{email,code,new_password}`; changes password and revokes all sessions.
- `POST /v1/auth/resend-verification` — `{email}`; queues a code when verification is pending.

## Storage and delivery

OTP codes are generated from OS randomness, purpose/email-bound with a server-side pepper, stored as SHA-256 digests, single-use, expiry/attempt-limited and resend-throttled. The code placed in the email outbox is AES-256-GCM encrypted and decrypted only by the email worker. Passwords use Argon2id. Existing Supabase-compatible bcrypt hashes can be verified and upgraded to Argon2id on successful login. Refresh tokens are opaque random 384-bit values; only SHA-256 digests are stored, and old digests are retained in `auth_refresh_token_history` for replay detection. Access JWTs are short-lived and checked against a live, non-revoked session on every protected request.

Email delivery uses a transactional outbox and the Resend API. Branded verification and password-reset HTML templates are in `src/workers/email.rs`. Update the sender name, verified sender domain, product links and support address before launch. Failed delivery is retried with bounded exponential backoff and eventually marked `dead`; a cleanup worker removes old completed outbox payloads.

Set `MAIL_PROVIDER=resend`, `RESEND_API_KEY`, and a verified `MAIL_FROM`. Production startup rejects missing email, storage, Firebase push, CORS and bootstrap-owner configuration. Never log OTP values, refresh tokens, provider credentials or full email-outbox payloads.
