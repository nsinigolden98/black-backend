-- Supporting tables for feed learning, abuse controls, media lifecycle and operations.
-- Source of truth remains PostgreSQL; Redis is only an acceleration/coordination layer.

CREATE TABLE content_topics (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), slug citext NOT NULL UNIQUE,
 display_name text NOT NULL, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE post_topics (
 post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
 topic_id uuid NOT NULL REFERENCES content_topics(id) ON DELETE CASCADE,
 confidence numeric(5,4) NOT NULL DEFAULT 1 CHECK(confidence BETWEEN 0 AND 1),
 source text NOT NULL DEFAULT 'author' CHECK(source IN ('author','system','moderator')),
 PRIMARY KEY(post_id,topic_id)
);
CREATE INDEX post_topics_topic_idx ON post_topics(topic_id,post_id);
CREATE TABLE user_interest_profiles (
 user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 topic_id uuid NOT NULL REFERENCES content_topics(id) ON DELETE CASCADE,
 affinity numeric(8,5) NOT NULL DEFAULT 0 CHECK(affinity BETWEEN -1 AND 1),
 confidence numeric(5,4) NOT NULL DEFAULT 0 CHECK(confidence BETWEEN 0 AND 1),
 updated_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY(user_id,topic_id)
);
CREATE INDEX interest_profiles_rank_idx ON user_interest_profiles(user_id,affinity DESC);
CREATE TABLE user_post_feedback (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
 feedback_type text NOT NULL CHECK(feedback_type IN ('like','comment','save','share','hide','not_interested','report','dwell')),
 dwell_ms integer CHECK(dwell_ms IS NULL OR dwell_ms>=0), created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX post_feedback_user_time_idx ON user_post_feedback(user_id,created_at DESC);
CREATE INDEX post_feedback_post_type_idx ON user_post_feedback(post_id,feedback_type);
CREATE TABLE feed_rank_snapshots (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 algorithm_version text NOT NULL, candidate_count integer NOT NULL CHECK(candidate_count>=0),
 generated_at timestamptz NOT NULL DEFAULT now(), expires_at timestamptz NOT NULL
);
CREATE INDEX feed_snapshots_user_expiry_idx ON feed_rank_snapshots(user_id,expires_at DESC);

CREATE TABLE security_events (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES app_users(id) ON DELETE SET NULL,
 event_type text NOT NULL, severity text NOT NULL DEFAULT 'info' CHECK(severity IN ('info','warning','high','critical')),
 ip_hash text, user_agent_hash text, metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
 occurred_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX security_events_user_time_idx ON security_events(user_id,occurred_at DESC);
CREATE INDEX security_events_severity_time_idx ON security_events(severity,occurred_at DESC);
CREATE TABLE login_attempts (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), email_hash text NOT NULL, ip_hash text NOT NULL,
 outcome text NOT NULL CHECK(outcome IN ('success','failure','challenge')),
 attempted_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX login_attempts_email_time_idx ON login_attempts(email_hash,attempted_at DESC);
CREATE INDEX login_attempts_ip_time_idx ON login_attempts(ip_hash,attempted_at DESC);

CREATE TABLE media_assets (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 object_key text NOT NULL UNIQUE, bucket text NOT NULL, media_type text NOT NULL,
 mime_type text NOT NULL, size_bytes bigint NOT NULL CHECK(size_bytes>0),
 checksum_sha256 text, width integer, height integer, duration_ms bigint,
 processing_status text NOT NULL DEFAULT 'pending' CHECK(processing_status IN ('pending','processing','ready','rejected','deleted')),
 visibility text NOT NULL DEFAULT 'private' CHECK(visibility IN ('private','public','unlisted')),
 created_at timestamptz NOT NULL DEFAULT now(), deleted_at timestamptz
);
CREATE INDEX media_assets_owner_idx ON media_assets(owner_id,created_at DESC);
CREATE TABLE media_upload_intents (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), owner_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
 object_key text NOT NULL UNIQUE, expected_mime_type text NOT NULL, expected_size_bytes bigint NOT NULL CHECK(expected_size_bytes>0),
 expires_at timestamptz NOT NULL, completed_at timestamptz, created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX media_upload_intents_expiry_idx ON media_upload_intents(expires_at) WHERE completed_at IS NULL;

CREATE TABLE background_jobs (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(), queue_name text NOT NULL, job_type text NOT NULL,
 payload jsonb NOT NULL, status text NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','processing','completed','failed','dead')),
 attempts integer NOT NULL DEFAULT 0, max_attempts integer NOT NULL DEFAULT 8,
 available_at timestamptz NOT NULL DEFAULT now(), locked_at timestamptz, locked_by text,
 last_error_code text, created_at timestamptz NOT NULL DEFAULT now(), completed_at timestamptz
);
CREATE INDEX background_jobs_claim_idx ON background_jobs(queue_name,available_at,created_at) WHERE status='pending';

-- Do not store raw IP addresses or raw device tokens in these telemetry tables.

CREATE UNIQUE INDEX storybook_book_views_unique_user_day_idx ON black_storybook_book_views(book_id,viewer_id,view_day) WHERE viewer_id IS NOT NULL;
CREATE UNIQUE INDEX storybook_story_views_unique_user_day_idx ON black_storybook_story_views(story_id,viewer_id,view_day) WHERE viewer_id IS NOT NULL;
CREATE INDEX storybook_book_views_book_day_idx ON black_storybook_book_views(book_id,view_day);
CREATE INDEX storybook_story_views_story_day_idx ON black_storybook_story_views(story_id,view_day);
CREATE INDEX feed_impressions_user_day_idx ON black_feed_impressions(user_id,impression_day DESC);
CREATE UNIQUE INDEX post_views_unique_user_day_idx ON black_post_view_events(post_id,viewer_id,view_day) WHERE viewer_id IS NOT NULL;
CREATE INDEX post_views_post_day_idx ON black_post_view_events(post_id,view_day);
CREATE INDEX status_stories_active_idx ON black_status_stories(expires_at DESC,created_at DESC);
CREATE INDEX status_stories_user_idx ON black_status_stories(user_id,created_at DESC);
