# BLACK schema inventory

The ordered SQL migrations are authoritative for the new standalone PostgreSQL schema. This inventory describes the generated target model; it is not proof that every column matches the live hosted Supabase database.

## Identity and security

`app_users`, `profiles`, `user_preferences`, `auth_sessions`, `auth_refresh_token_history`, `otp_challenges`, `password_reset_tokens`, `email_outbox`, `auth_rate_limit_buckets`, `login_attempts`, `security_events`, `idempotency_keys`.

## Social graph

`follows`, `follow_requests`, `blocks`, `muted_users`.

## Posts and engagement

`posts`, `post_media`, `media_assets`, `media_upload_intents`, `likes`, `comments`, `bookmarks`, `post_reposts`, `post_mentions`, `black_feed_impressions`, `black_post_view_events`, `user_activity_events`, `topics`, `post_topics`, `user_interest_profiles`.

## Communities and messaging

`communities`, `community_members`, `community_posts`, `community_messages`, `conversations`, `conversation_members`, `messages`.

## Opportunities

`opportunities`, `opportunity_responses`.

## Notifications and delivery

`notifications`, `notification_preferences`, `push_devices`, `notification_delivery_queue`.

## Moderation and administration

`reports`, `verification_requests`, `admin_roles`, `admin_audit_logs`, `platform_settings`, `announcements`, `app_releases`, `app_reviews`, `download_events`.

## Storybook and status

`black_storybook_books`, `black_storybook_series`, `black_storybook_chapters`, `black_storybook_social_stories`, `black_storybook_saved_books`, `black_storybook_reading_progress`, `black_storybook_book_views`, `black_storybook_story_views`, `black_status_stories`, `black_status_story_views`.

## Operations

`background_jobs`, `notification_delivery_queue`, `email_outbox`, `media_upload_intents`, and worker retry/retention columns support background processing.

## Modelling decisions

- Supabase `auth.users` is replaced by `app_users`; existing UUIDs can be preserved. Bcrypt password hashes are accepted and upgraded to Argon2id on successful login.
- Supabase Storage paths become object-storage keys. PostgreSQL stores keys and metadata, not file bytes.
- Supabase RLS policies become explicit Rust authorization checks and restrictive SQL queries. A route must not fetch private rows broadly and rely on React to hide them.
- Supabase RPCs become transactional service methods and explicit API endpoints.
- Realtime subscriptions become authenticated WebSockets backed by PostgreSQL LISTEN/NOTIFY and persisted events.
- Push tokens are hashed for uniqueness and encrypted at rest for provider delivery.
- Message bodies remain server-readable. No end-to-end encryption is claimed.

## Reconciliation required

The supplied source archive has five SQL migration files and the frontend references 28 RPC names. It does not contain all deployed function definitions, all live table columns, triggers, RLS policies or production dashboard changes. Exact historic semantics must be checked against the live database catalog before generating the final data importer or changing the frontend.
