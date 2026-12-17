-- BLACK standalone PostgreSQL schema. No Supabase auth/storage schema dependency.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE TABLE app_users (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), email citext NOT NULL UNIQUE,
 password_hash text NOT NULL, email_verified_at timestamptz, account_status text NOT NULL DEFAULT 'active' CHECK (account_status IN ('active','suspended','disabled','pending_deletion')),
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), deleted_at timestamptz
);
CREATE TABLE profiles (
 id uuid PRIMARY KEY REFERENCES app_users(id) ON DELETE CASCADE,
 username citext UNIQUE, display_name text NOT NULL DEFAULT '', bio text NOT NULL DEFAULT '', avatar_url text, avatar_path text, cover_path text,
 is_private boolean NOT NULL DEFAULT false, is_verified boolean NOT NULL DEFAULT false, verified_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
 CONSTRAINT profiles_username_format CHECK (username IS NULL OR username::text ~ '^[a-z0-9_]{3,24}$')
);
CREATE TABLE user_preferences (
 user_id uuid PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
 interests text[] NOT NULL DEFAULT '{}', theme text NOT NULL DEFAULT 'dark' CHECK(theme IN ('dark','light','blue','system')),
 notification_settings jsonb NOT NULL DEFAULT '{}'::jsonb, feed_settings jsonb NOT NULL DEFAULT '{}'::jsonb,
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE auth_sessions (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
 refresh_token_hash text NOT NULL UNIQUE, user_agent text, ip_hash text, created_at timestamptz NOT NULL DEFAULT now(),
 last_used_at timestamptz NOT NULL DEFAULT now(), expires_at timestamptz NOT NULL, revoked_at timestamptz
);
CREATE INDEX auth_sessions_user_active_idx ON auth_sessions(user_id, expires_at) WHERE revoked_at IS NULL;
CREATE TABLE otp_challenges (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES app_users(id) ON DELETE CASCADE,
 email citext NOT NULL, purpose text NOT NULL CHECK(purpose IN ('verify_email','login','password_reset','change_email')),
 code_hash text NOT NULL, attempts smallint NOT NULL DEFAULT 0 CHECK(attempts BETWEEN 0 AND 10),
 max_attempts smallint NOT NULL DEFAULT 5, expires_at timestamptz NOT NULL, consumed_at timestamptz,
 created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX otp_challenges_lookup_idx ON otp_challenges(email,purpose,created_at DESC);
CREATE TABLE password_reset_tokens (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
 token_hash text NOT NULL UNIQUE, expires_at timestamptz NOT NULL, used_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE email_outbox (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), recipient citext NOT NULL, template_key text NOT NULL,
 payload jsonb NOT NULL, status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','processing','sent','failed')),
 attempts integer NOT NULL DEFAULT 0, available_at timestamptz NOT NULL DEFAULT now(), sent_at timestamptz,
 last_error_code text, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX email_outbox_pending_idx ON email_outbox(available_at,created_at) WHERE status IN ('pending','failed');

CREATE TABLE follows ( follower_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, following_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(follower_id,following_id), CHECK(follower_id<>following_id) );
CREATE INDEX follows_following_idx ON follows(following_id,follower_id);
CREATE TABLE follow_requests ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), requester_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, target_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','accepted','declined','cancelled')), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), UNIQUE(requester_id,target_id), CHECK(requester_id<>target_id) );
CREATE INDEX follow_requests_target_status_idx ON follow_requests(target_id,status,created_at DESC);
CREATE TABLE blocks ( blocker_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, blocked_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(blocker_id,blocked_id), CHECK(blocker_id<>blocked_id) );
CREATE TABLE muted_users ( muter_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, muted_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(muter_id,muted_id), CHECK(muter_id<>muted_id) );

CREATE TABLE posts (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 content text NOT NULL CHECK(length(trim(content))>0), intent text, category text, quoted_post_id uuid REFERENCES posts(id) ON DELETE SET NULL,
 visibility text NOT NULL DEFAULT 'public' CHECK(visibility IN ('public','followers','private','community')),
 status text NOT NULL DEFAULT 'published' CHECK(status IN ('draft','published','hidden','removed')),
 moderation_status text NOT NULL DEFAULT 'clear' CHECK(moderation_status IN ('clear','pending','limited','removed')),
 created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), deleted_at timestamptz
);
CREATE INDEX posts_created_idx ON posts(created_at DESC,id DESC) WHERE deleted_at IS NULL AND status='published';
CREATE INDEX posts_user_created_idx ON posts(user_id,created_at DESC,id DESC);
CREATE INDEX posts_category_created_idx ON posts(category,created_at DESC) WHERE status='published' AND deleted_at IS NULL;
CREATE TABLE post_media ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, storage_path text NOT NULL UNIQUE, media_type text, file_size_bytes bigint CHECK(file_size_bytes IS NULL OR file_size_bytes>=0), width integer, height integer, created_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX post_media_post_idx ON post_media(post_id);
CREATE TABLE likes ( post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(post_id,user_id) );
CREATE INDEX likes_user_idx ON likes(user_id,created_at DESC);
CREATE TABLE comments ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, parent_comment_id uuid REFERENCES comments(id) ON DELETE CASCADE, content text NOT NULL CHECK(length(trim(content))>0), status text NOT NULL DEFAULT 'published' CHECK(status IN ('published','hidden','removed')), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX comments_post_created_idx ON comments(post_id,created_at,id);
CREATE TABLE bookmarks ( user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(user_id,post_id) );
CREATE TABLE post_reposts ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, quote_post_id uuid REFERENCES posts(id) ON DELETE SET NULL, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(post_id,user_id) );
CREATE TABLE post_mentions ( post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, mentioned_user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(post_id,mentioned_user_id) );

CREATE TABLE communities ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL CHECK(length(trim(name))>0), slug citext NOT NULL UNIQUE, description text NOT NULL DEFAULT '', created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, visibility text NOT NULL DEFAULT 'public' CHECK(visibility IN ('public','private')), avatar_path text, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE community_members ( community_id uuid NOT NULL REFERENCES communities(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, role text NOT NULL DEFAULT 'member' CHECK(role IN ('owner','moderator','member')), created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(community_id,user_id) );
CREATE TABLE community_posts ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), community_id uuid NOT NULL REFERENCES communities(id) ON DELETE CASCADE, post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(community_id,post_id) );
CREATE TABLE conversations ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), created_by uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, type text NOT NULL DEFAULT 'direct' CHECK(type IN ('direct','group')), title text, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE conversation_members ( conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, role text NOT NULL DEFAULT 'member' CHECK(role IN ('owner','member')), joined_at timestamptz NOT NULL DEFAULT now(), last_read_at timestamptz, PRIMARY KEY(conversation_id,user_id) );
CREATE TABLE messages ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), conversation_id uuid NOT NULL REFERENCES conversations(id) ON DELETE CASCADE, sender_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, content text NOT NULL CHECK(length(trim(content))>0), message_type text NOT NULL DEFAULT 'text' CHECK(message_type IN ('text','image','file','system')), attachment_path text, created_at timestamptz NOT NULL DEFAULT now(), edited_at timestamptz, deleted_at timestamptz );
CREATE INDEX messages_conversation_cursor_idx ON messages(conversation_id,created_at DESC,id DESC);
CREATE TABLE community_messages ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), community_id uuid NOT NULL REFERENCES communities(id) ON DELETE CASCADE, sender_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, content text NOT NULL CHECK(length(trim(content))>0), created_at timestamptz NOT NULL DEFAULT now(), edited_at timestamptz );
CREATE INDEX community_messages_cursor_idx ON community_messages(community_id,created_at DESC,id DESC);

CREATE TABLE opportunities ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), creator_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, title text NOT NULL CHECK(length(trim(title))>0), description text NOT NULL DEFAULT '', type text NOT NULL, status text NOT NULL DEFAULT 'open' CHECK(status IN ('draft','open','closed','removed')), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX opportunities_status_created_idx ON opportunities(status,created_at DESC);
CREATE TABLE opportunity_responses ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), opportunity_id uuid NOT NULL REFERENCES opportunities(id) ON DELETE CASCADE, user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, message text NOT NULL DEFAULT '', status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','accepted','declined')), created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(opportunity_id,user_id) );

CREATE TABLE notifications ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, type text NOT NULL, actor_id uuid REFERENCES profiles(id) ON DELETE SET NULL, entity_type text, entity_id uuid, message text NOT NULL DEFAULT '', read_at timestamptz, created_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX notifications_user_unread_idx ON notifications(user_id,created_at DESC) WHERE read_at IS NULL;
CREATE TABLE notification_preferences ( user_id uuid PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE, preferences jsonb NOT NULL DEFAULT '{}'::jsonb, updated_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE push_devices ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, platform text NOT NULL CHECK(platform IN ('ios','android','web')), token_hash text NOT NULL UNIQUE, token_ciphertext text, enabled boolean NOT NULL DEFAULT true, last_seen_at timestamptz NOT NULL DEFAULT now(), created_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE notification_delivery_queue ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), notification_id uuid NOT NULL REFERENCES notifications(id) ON DELETE CASCADE, channel text NOT NULL CHECK(channel IN ('push','email')), status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','processing','sent','failed')), attempts integer NOT NULL DEFAULT 0, available_at timestamptz NOT NULL DEFAULT now(), delivered_at timestamptz, last_error_code text, UNIQUE(notification_id,channel) );
CREATE INDEX notification_delivery_pending_idx ON notification_delivery_queue(available_at) WHERE status IN ('pending','failed');

CREATE TABLE reports ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reporter_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, target_type text NOT NULL, target_id uuid NOT NULL, reason text NOT NULL, details text, status text NOT NULL DEFAULT 'open' CHECK(status IN ('open','reviewing','resolved','dismissed')), assigned_to uuid REFERENCES profiles(id) ON DELETE SET NULL, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX reports_status_created_idx ON reports(status,created_at DESC);
CREATE TABLE verification_requests ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')), evidence jsonb NOT NULL DEFAULT '{}'::jsonb, reviewer_id uuid REFERENCES profiles(id), reviewed_at timestamptz, created_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE admin_roles ( user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE, role text NOT NULL CHECK(role IN ('owner','admin','moderator','support')), granted_by uuid REFERENCES app_users(id), created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(user_id,role) );
CREATE TABLE admin_audit_logs ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), actor_id uuid REFERENCES app_users(id) ON DELETE SET NULL, action text NOT NULL, target_type text, target_id uuid, reason text, metadata jsonb NOT NULL DEFAULT '{}'::jsonb, created_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX admin_audit_created_idx ON admin_audit_logs(created_at DESC);
CREATE TABLE platform_settings ( key text PRIMARY KEY, value jsonb NOT NULL, updated_by uuid REFERENCES app_users(id), updated_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE app_releases ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), platform text NOT NULL, version text NOT NULL, build_number integer, release_notes text NOT NULL DEFAULT '', download_url text, mandatory boolean NOT NULL DEFAULT false, published_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(platform,version) );
CREATE TABLE app_reviews ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id) ON DELETE SET NULL, rating smallint NOT NULL CHECK(rating BETWEEN 1 AND 5), review text, status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')), created_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE download_events ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id) ON DELETE SET NULL, release_id uuid REFERENCES app_releases(id) ON DELETE SET NULL, platform text NOT NULL, created_at timestamptz NOT NULL DEFAULT now() );
CREATE TABLE announcements ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), title text NOT NULL, body text NOT NULL, active boolean NOT NULL DEFAULT false, starts_at timestamptz, ends_at timestamptz, created_by uuid REFERENCES app_users(id), created_at timestamptz NOT NULL DEFAULT now() );

-- Storybook domain (separate tables; existing BLACK identity/posts/notifications reused).
CREATE TABLE black_storybook_books ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), author_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, title text NOT NULL CHECK(char_length(title) BETWEEN 1 AND 140), subtitle text, description text NOT NULL DEFAULT '' CHECK(char_length(description)<=600), category text NOT NULL DEFAULT 'Other', cover_path text, about_author text, status text NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','published','archived')), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), published_at timestamptz );
CREATE INDEX storybook_books_author_updated_idx ON black_storybook_books(author_id,updated_at DESC);
CREATE INDEX storybook_books_discovery_idx ON black_storybook_books(updated_at DESC) WHERE status='published';
CREATE TABLE black_storybook_series ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), book_id uuid NOT NULL REFERENCES black_storybook_books(id) ON DELETE CASCADE, title text NOT NULL CHECK(char_length(title) BETWEEN 1 AND 140), description text, position integer NOT NULL DEFAULT 0, created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(book_id,position), UNIQUE(id,book_id) );
CREATE TABLE black_storybook_chapters ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), book_id uuid NOT NULL REFERENCES black_storybook_books(id) ON DELETE CASCADE, series_id uuid NOT NULL, author_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, title text NOT NULL CHECK(char_length(title) BETWEEN 1 AND 180), body jsonb NOT NULL DEFAULT '{"format":"html","html":""}'::jsonb, excerpt text, status text NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','published','archived')), position integer NOT NULL DEFAULT 0, published_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), UNIQUE(book_id,position), FOREIGN KEY(series_id,book_id) REFERENCES black_storybook_series(id,book_id) ON DELETE CASCADE );
CREATE INDEX storybook_chapters_book_status_idx ON black_storybook_chapters(book_id,status,position);
CREATE TABLE black_storybook_social_stories ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), author_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, title text NOT NULL CHECK(char_length(title) BETWEEN 1 AND 90), description text NOT NULL DEFAULT '', category text NOT NULL DEFAULT 'Other', cover_path text NOT NULL, body jsonb NOT NULL DEFAULT '{}'::jsonb, status text NOT NULL DEFAULT 'published' CHECK(status IN ('draft','published','archived')), expires_at timestamptz, created_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX storybook_social_active_idx ON black_storybook_social_stories(created_at DESC) WHERE status='published';
CREATE TABLE black_storybook_saved_books ( book_id uuid NOT NULL REFERENCES black_storybook_books(id) ON DELETE CASCADE, reader_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(book_id,reader_id) );
CREATE TABLE black_storybook_reading_progress ( reader_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, book_id uuid NOT NULL REFERENCES black_storybook_books(id) ON DELETE CASCADE, chapter_id uuid NOT NULL REFERENCES black_storybook_chapters(id) ON DELETE CASCADE, progress_percent numeric(5,2) NOT NULL DEFAULT 0 CHECK(progress_percent BETWEEN 0 AND 100), last_read_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(reader_id,chapter_id) );
CREATE TABLE black_storybook_book_views ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), book_id uuid NOT NULL REFERENCES black_storybook_books(id) ON DELETE CASCADE, viewer_id uuid REFERENCES profiles(id) ON DELETE SET NULL, viewer_fingerprint text, view_day date NOT NULL DEFAULT (now() AT TIME ZONE 'utc')::date, viewed_at timestamptz NOT NULL DEFAULT now(), CHECK(viewer_id IS NOT NULL OR viewer_fingerprint IS NOT NULL) );
CREATE TABLE black_storybook_story_views ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), story_id uuid NOT NULL REFERENCES black_storybook_social_stories(id) ON DELETE CASCADE, viewer_id uuid REFERENCES profiles(id) ON DELETE SET NULL, viewer_fingerprint text, view_day date NOT NULL DEFAULT (now() AT TIME ZONE 'utc')::date, viewed_at timestamptz NOT NULL DEFAULT now(), CHECK(viewer_id IS NOT NULL OR viewer_fingerprint IS NOT NULL) );
CREATE INDEX storybook_book_views_book_time_idx ON black_storybook_book_views(book_id,viewed_at DESC);
CREATE INDEX storybook_story_views_story_time_idx ON black_storybook_story_views(story_id,viewed_at DESC);
CREATE TABLE black_feed_impressions ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, impression_day date NOT NULL DEFAULT (now() AT TIME ZONE 'utc')::date, dwell_ms integer NOT NULL DEFAULT 0 CHECK(dwell_ms>=0), created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(user_id,post_id,impression_day) );
CREATE INDEX feed_impressions_user_time_idx ON black_feed_impressions(user_id,created_at DESC);
CREATE TABLE black_post_view_events ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, viewer_id uuid REFERENCES profiles(id) ON DELETE SET NULL, viewer_fingerprint text, view_day date NOT NULL DEFAULT (now() AT TIME ZONE 'utc')::date, viewed_at timestamptz NOT NULL DEFAULT now(), CHECK(viewer_id IS NOT NULL OR viewer_fingerprint IS NOT NULL) );
CREATE INDEX post_views_post_time_idx ON black_post_view_events(post_id,view_day);
CREATE TABLE black_status_stories ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, text text NOT NULL DEFAULT '', media_path text, background text NOT NULL DEFAULT '#12365b', expires_at timestamptz NOT NULL DEFAULT now()+interval '24 hours', created_at timestamptz NOT NULL DEFAULT now(), CHECK(length(btrim(text))>0 OR media_path IS NOT NULL), CHECK(length(text)<=700) );
CREATE INDEX status_stories_active_idx ON black_status_stories(expires_at DESC,created_at DESC);
CREATE TABLE black_status_story_views ( story_id uuid NOT NULL REFERENCES black_status_stories(id) ON DELETE CASCADE, viewer_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, viewed_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(story_id,viewer_id) );

CREATE TABLE idempotency_keys ( actor_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE, key text NOT NULL, request_hash text NOT NULL, response_status integer, response_body jsonb, created_at timestamptz NOT NULL DEFAULT now(), expires_at timestamptz NOT NULL, PRIMARY KEY(actor_id,key) );
CREATE INDEX idempotency_expiry_idx ON idempotency_keys(expires_at);
CREATE TABLE user_activity_events ( id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id) ON DELETE SET NULL, event_type text NOT NULL, entity_type text, entity_id uuid, properties jsonb NOT NULL DEFAULT '{}'::jsonb, occurred_at timestamptz NOT NULL DEFAULT now() );
CREATE INDEX activity_user_time_idx ON user_activity_events(user_id,occurred_at DESC);

-- updated_at is maintained by application services. The app DB role must not own schema.
