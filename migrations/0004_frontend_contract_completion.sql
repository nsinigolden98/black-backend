-- Complete columns observed in the supplied BLACK frontend source.
ALTER TABLE notification_preferences ADD COLUMN IF NOT EXISTS push_enabled boolean NOT NULL DEFAULT false;
ALTER TABLE notification_preferences ADD COLUMN IF NOT EXISTS in_app_enabled boolean NOT NULL DEFAULT true;
ALTER TABLE notification_preferences ADD COLUMN IF NOT EXISTS categories jsonb NOT NULL DEFAULT '{}'::jsonb;
ALTER TABLE app_releases ADD COLUMN IF NOT EXISTS minimum_os text;
ALTER TABLE app_releases ADD COLUMN IF NOT EXISTS is_latest boolean NOT NULL DEFAULT false;
ALTER TABLE app_releases ADD COLUMN IF NOT EXISTS is_published boolean NOT NULL DEFAULT false;
ALTER TABLE app_releases ADD COLUMN IF NOT EXISTS created_at timestamptz NOT NULL DEFAULT now();
CREATE UNIQUE INDEX IF NOT EXISTS app_reviews_one_per_user_idx ON app_reviews(user_id) WHERE user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS app_releases_one_latest_per_platform_idx ON app_releases(platform) WHERE is_latest AND is_published;
CREATE INDEX IF NOT EXISTS app_releases_public_idx ON app_releases(platform,is_published,is_latest,created_at DESC);

CREATE OR REPLACE FUNCTION black_emit_social_notification() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE recipient uuid; actor uuid; entity uuid; kind text; msg text;
BEGIN
 IF TG_TABLE_NAME='likes' THEN actor:=NEW.user_id;entity:=NEW.post_id;SELECT user_id INTO recipient FROM posts WHERE id=NEW.post_id;kind:='like';msg:='Someone liked your post.';
 ELSIF TG_TABLE_NAME='comments' THEN actor:=NEW.user_id;entity:=NEW.post_id;SELECT user_id INTO recipient FROM posts WHERE id=NEW.post_id;kind:='comment';msg:='Someone commented on your post.';
 ELSIF TG_TABLE_NAME='follows' THEN actor:=NEW.follower_id;recipient:=NEW.following_id;entity:=NEW.following_id;kind:='follow';msg:='Someone followed you.';
 ELSE RETURN NEW; END IF;
 IF recipient IS NOT NULL AND recipient<>actor THEN
  INSERT INTO notifications(user_id,type,actor_id,entity_type,entity_id,message) VALUES(recipient,kind,actor,TG_TABLE_NAME,entity,msg);
 END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_like ON likes;
CREATE TRIGGER black_notify_like AFTER INSERT ON likes FOR EACH ROW EXECUTE FUNCTION black_emit_social_notification();
DROP TRIGGER IF EXISTS black_notify_comment ON comments;
CREATE TRIGGER black_notify_comment AFTER INSERT ON comments FOR EACH ROW WHEN (NEW.status='published') EXECUTE FUNCTION black_emit_social_notification();
DROP TRIGGER IF EXISTS black_notify_follow ON follows;
CREATE TRIGGER black_notify_follow AFTER INSERT ON follows FOR EACH ROW EXECUTE FUNCTION black_emit_social_notification();

CREATE OR REPLACE FUNCTION black_queue_push_delivery() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN INSERT INTO notification_delivery_queue(notification_id,channel) VALUES(NEW.id,'push') ON CONFLICT(notification_id,channel) DO NOTHING; RETURN NEW; END $$;
DROP TRIGGER IF EXISTS black_notification_push_queue ON notifications;
CREATE TRIGGER black_notification_push_queue AFTER INSERT ON notifications FOR EACH ROW EXECUTE FUNCTION black_queue_push_delivery();
ALTER TABLE notification_delivery_queue DROP CONSTRAINT IF EXISTS notification_delivery_queue_status_check;
ALTER TABLE notification_delivery_queue ADD CONSTRAINT notification_delivery_queue_status_check CHECK(status IN ('pending','processing','sent','failed','skipped'));
CREATE OR REPLACE FUNCTION black_notify_user_channel() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE target uuid; payload json;
BEGIN
 IF TG_TABLE_NAME='notifications' THEN target:=NEW.user_id; payload:=json_build_object('event','notification.created','id',NEW.id,'type',NEW.type,'created_at',NEW.created_at);
 ELSIF TG_TABLE_NAME='messages' THEN
  FOR target IN SELECT user_id FROM conversation_members WHERE conversation_id=NEW.conversation_id AND user_id<>NEW.sender_id LOOP
   PERFORM pg_notify('black_user_'||target::text,json_build_object('event','message.created','conversation_id',NEW.conversation_id,'message_id',NEW.id,'sender_id',NEW.sender_id)::text);
  END LOOP; RETURN NEW;
 ELSE RETURN NEW; END IF;
 PERFORM pg_notify('black_user_'||target::text,payload::text); RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_user_notification ON notifications;
CREATE TRIGGER black_notify_user_notification AFTER INSERT ON notifications FOR EACH ROW EXECUTE FUNCTION black_notify_user_channel();
DROP TRIGGER IF EXISTS black_notify_user_message ON messages;
CREATE TRIGGER black_notify_user_message AFTER INSERT ON messages FOR EACH ROW EXECUTE FUNCTION black_notify_user_channel();
