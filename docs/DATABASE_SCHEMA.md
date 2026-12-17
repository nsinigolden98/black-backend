# BLACK PostgreSQL data model

The canonical implementation is the ordered SQL migration set in `migrations/`. SQLx applies it on API startup. This document groups the stored data; the migrations define exact column types, nullability, foreign keys, checks and indexes.

## Identity and authentication

- `app_users`: account identity, unique email, Argon2id password hash, email verification, account state and deletion metadata. Never store plaintext passwords.
- `profiles`: public profile fields and privacy/verification state, keyed to the account UUID.
- `user_preferences`: theme and interest preferences.
- `auth_sessions`: current refresh-token digest, session metadata, expiry and revocation.
- `auth_refresh_token_history`: prior refresh-token digests for replay detection.
- `otp_challenges`: email, purpose, peppered code digest, attempt count, expiry and consumption time.
- `email_outbox`: transactional email jobs; OTP code values are AES-256-GCM encrypted in payloads and decrypted only by the worker.
- `auth_rate_limit_buckets`: hashed identity/action counters. Redis is used for atomic distributed counters when configured; PostgreSQL is the fallback.
- `security_events`, `login_attempts`, `password_reset_tokens`, `idempotency_keys`: audit, abuse prevention, reset and request-replay support.

## Social graph and content

- `follows`, `follow_requests`, `blocks`, `muted_users` store graph and safety relationships.
- `posts`, `post_media`, `post_mentions`, `post_reposts`, `likes`, `comments`, `bookmarks` store content and interactions.
- `communities`, `community_members`, `community_posts`, `community_messages` store communities and their activity.
- `conversations`, `conversation_members`, `messages` store direct/group chat. Message bodies are currently server-readable; this implementation does not claim end-to-end encryption.
- `black_status_stories`, `black_status_story_views` store 24-hour status stories.

## Storybook

- `black_storybook_books`, `black_storybook_series`, `black_storybook_chapters` store long-form books and ordered chapters.
- `black_storybook_social_stories` stores standalone Storybook stories.
- `black_storybook_saved_books`, `black_storybook_reading_progress` store reading library and progress.
- `black_storybook_book_views`, `black_storybook_story_views` store unique per-viewer/day analytics.

## Platform operations

- `notifications`, `notification_preferences`, `push_devices`, `notification_delivery_queue` store in-app events and push delivery. Device tokens are encrypted at rest; only their hashes are used for uniqueness.
- `opportunities`, `opportunity_responses` store opportunities and applications.
- `reports`, `verification_requests`, `admin_roles`, `admin_audit_logs`, `platform_settings` store moderation, verification and platform administration.
- `app_releases`, `app_reviews`, `download_events`, `announcements` store app distribution and review data.
- `media_assets`, `media_upload_intents` store metadata and ownership only. Binary content is stored in the S3-compatible object store, never in PostgreSQL.
- `user_activity_events`, `black_feed_impressions`, `black_post_view_events`, `post_topics`, `topics`, `user_interest_profiles` support analytics and recommendations.
- `background_jobs` stores durable jobs for future processing modules.

## Storage and access rules

1. All relationships use UUID keys and foreign keys; deletes cascade only where ownership semantics require it.
2. User identity comes from a verified access token and active server-side session, never from a trusted client-supplied user ID.
3. All SQL is parameterized. Dynamic admin moderation uses a fixed allowlist of SQL statements.
4. Media object keys are namespaced by owner (`users/{uuid}/...`). The database stores metadata, not binary file bytes.
5. Refresh tokens, OTPs, and device tokens are never stored in plaintext. Email outbox payloads use authenticated encryption.
6. The database role used by the app should not own the schema; migrations should run with a separate deployment/migration role where practical.
7. Backups must be encrypted, retained and periodically restored into a separate database to prove recovery.
