-- Security and operational hardening added after implementation review.
CREATE TABLE auth_refresh_token_history (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 session_id uuid NOT NULL REFERENCES auth_sessions(id) ON DELETE CASCADE,
 user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
 token_hash text NOT NULL UNIQUE,
 rotated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX auth_refresh_history_user_idx ON auth_refresh_token_history(user_id,rotated_at DESC);
CREATE INDEX auth_refresh_history_session_idx ON auth_refresh_token_history(session_id,rotated_at DESC);
CREATE INDEX email_outbox_recovery_idx ON email_outbox(status,created_at) WHERE status IN ('pending','failed','processing');
CREATE INDEX notifications_user_unread_idx ON notifications(user_id,created_at DESC) WHERE read_at IS NULL;
CREATE INDEX messages_conversation_cursor_idx ON messages(conversation_id,created_at DESC,id DESC) WHERE deleted_at IS NULL;
CREATE INDEX comments_user_created_idx ON comments(user_id,created_at DESC);
CREATE INDEX opportunities_status_created_idx ON opportunities(status,created_at DESC);
CREATE INDEX storybook_books_discovery_idx ON black_storybook_books(status,published_at DESC) WHERE status='published';
CREATE INDEX storybook_chapters_book_order_idx ON black_storybook_chapters(book_id,position) WHERE status='published';
CREATE INDEX status_stories_user_expiry_idx ON black_status_stories(user_id,expires_at DESC);
CREATE TABLE auth_rate_limit_buckets (
 key_hash text NOT NULL,
 action text NOT NULL,
 window_started_at timestamptz NOT NULL,
 hits integer NOT NULL CHECK(hits>=0),
 updated_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(key_hash,action)
);
CREATE INDEX auth_rate_limit_cleanup_idx ON auth_rate_limit_buckets(updated_at);
