ALTER TABLE post_reposts ADD COLUMN IF NOT EXISTS quote_content text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS category text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS legal_or_public_name text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS organization text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS website_url text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS evidence_url text;
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS explanation text NOT NULL DEFAULT '';
ALTER TABLE verification_requests ADD COLUMN IF NOT EXISTS reviewer_note text;
CREATE INDEX IF NOT EXISTS verification_requests_user_created_idx ON verification_requests(user_id,created_at DESC);
CREATE INDEX IF NOT EXISTS verification_requests_status_created_idx ON verification_requests(status,created_at DESC);

ALTER TABLE verification_requests DROP CONSTRAINT IF EXISTS verification_requests_status_check;
ALTER TABLE verification_requests ADD CONSTRAINT verification_requests_status_check CHECK(status IN ('pending','in_review','approved','rejected'));
