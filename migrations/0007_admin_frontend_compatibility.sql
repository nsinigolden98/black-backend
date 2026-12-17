ALTER TABLE app_users ADD COLUMN IF NOT EXISTS suspended_until timestamptz;
ALTER TABLE app_users DROP CONSTRAINT IF EXISTS app_users_account_status_check;
ALTER TABLE app_users ADD CONSTRAINT app_users_account_status_check CHECK(account_status IN ('active','suspended','disabled','banned','frozen','pending_deletion'));
ALTER TABLE app_reviews DROP CONSTRAINT IF EXISTS app_reviews_status_check;
ALTER TABLE app_reviews ADD CONSTRAINT app_reviews_status_check CHECK(status IN ('pending','approved','rejected','hidden'));
ALTER TABLE admin_roles DROP CONSTRAINT IF EXISTS admin_roles_role_check;
ALTER TABLE admin_roles ADD CONSTRAINT admin_roles_role_check CHECK(role IN ('owner','admin','super_admin','moderator','support','analytics'));

CREATE UNIQUE INDEX IF NOT EXISTS posts_user_quoted_intent_unique_idx ON posts(user_id,quoted_post_id,intent) WHERE quoted_post_id IS NOT NULL AND intent IN ('Repost','Quote post');
CREATE OR REPLACE FUNCTION black_notify_follow_request() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO notifications(user_id,type,actor_id,entity_type,entity_id,message)
 VALUES(NEW.target_id,'follow_request',NEW.requester_id,'profile',NEW.requester_id,'Someone requested to follow you.');
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_follow_request_insert ON follow_requests;
CREATE TRIGGER black_notify_follow_request_insert AFTER INSERT ON follow_requests FOR EACH ROW WHEN (NEW.status='pending') EXECUTE FUNCTION black_notify_follow_request();

CREATE OR REPLACE FUNCTION black_notify_repost() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE recipient uuid;
BEGIN
 SELECT user_id INTO recipient FROM posts WHERE id=NEW.post_id;
 IF recipient IS NOT NULL AND recipient<>NEW.user_id THEN
  INSERT INTO notifications(user_id,type,actor_id,entity_type,entity_id,message)
  VALUES(recipient,'repost',NEW.user_id,'post',NEW.post_id,'Someone reposted your post.');
 END IF;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_repost_insert ON post_reposts;
CREATE TRIGGER black_notify_repost_insert AFTER INSERT ON post_reposts FOR EACH ROW EXECUTE FUNCTION black_notify_repost();
CREATE OR REPLACE FUNCTION black_notify_message_members() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE recipient uuid;
BEGIN
 FOR recipient IN SELECT user_id FROM conversation_members WHERE conversation_id=NEW.conversation_id AND user_id<>NEW.sender_id LOOP
  INSERT INTO notifications(user_id,type,actor_id,entity_type,entity_id,message)
  VALUES(recipient,'message',NEW.sender_id,'conversation',NEW.conversation_id,'You received a new message.');
 END LOOP;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_message_members_insert ON messages;
CREATE TRIGGER black_notify_message_members_insert AFTER INSERT ON messages FOR EACH ROW EXECUTE FUNCTION black_notify_message_members();

CREATE OR REPLACE FUNCTION black_notify_community_members() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE recipient uuid;
BEGIN
 FOR recipient IN SELECT user_id FROM community_members WHERE community_id=NEW.community_id AND user_id<>NEW.sender_id LOOP
  INSERT INTO notifications(user_id,type,actor_id,entity_type,entity_id,message)
  VALUES(recipient,'community_message',NEW.sender_id,'community',NEW.community_id,'There is a new community message.');
 END LOOP;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_notify_community_message_members_insert ON community_messages;
CREATE TRIGGER black_notify_community_message_members_insert AFTER INSERT ON community_messages FOR EACH ROW EXECUTE FUNCTION black_notify_community_members();

CREATE OR REPLACE FUNCTION black_realtime_community_message() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE recipient uuid;
BEGIN
 FOR recipient IN SELECT user_id FROM community_members WHERE community_id=NEW.community_id AND user_id<>NEW.sender_id LOOP
  PERFORM pg_notify('black_user_'||recipient::text,json_build_object('event','community_message.created','community_id',NEW.community_id,'message_id',NEW.id,'sender_id',NEW.sender_id)::text);
 END LOOP;
 RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS black_realtime_community_message_insert ON community_messages;
CREATE TRIGGER black_realtime_community_message_insert AFTER INSERT ON community_messages FOR EACH ROW EXECUTE FUNCTION black_realtime_community_message();
