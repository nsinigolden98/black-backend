ALTER TABLE email_outbox ADD COLUMN IF NOT EXISTS max_attempts integer NOT NULL DEFAULT 8;
ALTER TABLE email_outbox DROP CONSTRAINT IF EXISTS email_outbox_status_check;
ALTER TABLE email_outbox ADD CONSTRAINT email_outbox_status_check CHECK(status IN ('pending','processing','sent','failed','dead'));
ALTER TABLE notification_delivery_queue ADD COLUMN IF NOT EXISTS max_attempts integer NOT NULL DEFAULT 8;
ALTER TABLE notification_delivery_queue DROP CONSTRAINT IF EXISTS notification_delivery_queue_status_check;
ALTER TABLE notification_delivery_queue ADD CONSTRAINT notification_delivery_queue_status_check CHECK(status IN ('pending','processing','sent','failed','skipped','dead'));
CREATE INDEX IF NOT EXISTS email_outbox_retry_idx ON email_outbox(status,available_at) WHERE status IN ('pending','failed','processing');
CREATE INDEX IF NOT EXISTS notification_queue_retry_idx ON notification_delivery_queue(channel,status,available_at) WHERE status IN ('pending','failed','processing');
ALTER TABLE email_outbox ADD COLUMN IF NOT EXISTS locked_at timestamptz;
