# Security baseline and production gates

Security is layered; no language or hosting provider makes a system airtight. This repository implements several controls, but the gates below still require external verification before production.

## Implemented controls

- Argon2id password hashing. Legacy bcrypt hashes are verified and upgraded after successful login.
- CSPRNG OTPs, purpose/email-bound peppered digests, AES-256-GCM encrypted outbox payloads, single-use/expiry/attempt limits and resend throttling.
- Short-lived signed access JWTs, opaque refresh tokens stored as hashes, rotation history and replay-triggered session-family revocation.
- Session and account-status checks on protected routes; SQLx parameter binding; bounded page sizes; request body limits; security response headers; exact CORS allowlist in production.
- Server-side ownership/privacy/block/mute/follow/community/conversation checks in implemented handlers.
- Redis atomic rate limiting for auth/PDF extraction with PostgreSQL fallback.
- Encrypted push-device tokens, transactional email/push outboxes, retry limits and dead states.
- Presigned S3-compatible media upload/download, MIME/size checks and object ownership checks.
- Admin role checks, reason capture and audit rows for implemented admin actions.

## Required before launch

- Run a full security review of every endpoint and every frontend operation. Some feature routes and RPC replacements remain incomplete; this API is not yet a drop-in production replacement.
- Add global IP/device rate limits to search, messaging, media, reports and public endpoints; current rate limits primarily cover auth and PDF extraction.
- Add malware scanning, image re-encoding, video thumbnail/transcoding and stronger file signature validation. The current upload flow checks declared MIME and object size, not a full antivirus pipeline.
- Configure DB least privilege and separate migration credentials. Render-managed DB roles and grants must be inspected.
- Add production observability, alerting, secret rotation runbooks, dependency scanning, SAST/DAST and penetration tests.
- Complete privacy review for all direct messages, community membership and Storybook analytics. Direct messages are stored server-readable; end-to-end encryption is not implemented.
- Test refresh-token replay, OTP edge cases, media access across every visibility type, admin role escalation, data export/deletion and backup restore.

## Authorization

Deny by default. The authenticated user ID must come from a validated JWT and active server-side session, never from a trusted client-supplied user ID. Ownership, privacy, block/mute, community membership and conversation membership must be enforced server-side. Admin operations require role checks and audit logging. Never expose DB credentials or provider secrets to frontend builds.

## Operational safeguards

Use TLS for external connections and private networking for app-to-DB/Redis. Keep secrets in Render environment variables. Encrypt backups and periodically restore them. Use a separate migration role for DDL where practical. Apply strict CORS origins; CSRF protection is required if browser cookies are later introduced. Never use the live Supabase database for tests.

**No production cutover is approved by this repository.** Compile, integration, migration, load, restore and security tests must pass first.
