# Frontend source inventory used to derive the backend

This inventory was extracted from the supplied `/mnt/data/Black.zip` source archive. It records literal `.from(...)`, storage bucket and `.rpc(...)` calls found under `src/`; it is not a complete live Supabase catalog export.

## Direct table/storage references

`app_releases`, `app_reviews`, `black_feed_impressions`, `black_status_stories`, `black_storybook_book_views`, `black_storybook_books`, `black_storybook_chapters`, `black_storybook_reading_progress`, `black_storybook_saved_books`, `black_storybook_series`, `black_storybook_social_stories`, `black_storybook_story_views`, `blocks`, `bookmarks`, `comments`, `communities`, `community_members`, `community_messages`, `community_posts`, `conversation_members`, `conversations`, `follow_requests`, `follows`, `likes`, `messages`, `muted_users`, `notification_preferences`, `notifications`, `opportunities`, `post_media`, `post_reposts`, `posts`, `profiles`, `push_devices`, `user_preferences`, `verification_requests`.

Storage bucket: `black-media`.

## RPC references

28 RPC names were found, including multiline call sites:

`black_add_post_mentions`, `black_admin_grant_role`, `black_admin_list_admins`, `black_admin_list_audit`, `black_admin_list_reports`, `black_admin_list_reviews`, `black_admin_moderate_content`, `black_admin_publish_release`, `black_admin_revoke_role`, `black_admin_role`, `black_admin_search_users`, `black_admin_set_announcement`, `black_admin_set_user_status`, `black_admin_stats`, `black_admin_update_report`, `black_admin_update_review`, `black_bootstrap_owner`, `black_community_stats`, `black_create_conversation`, `black_download_stats`, `black_get_post_view_counts`, `black_is_admin`, `black_public_announcement`, `black_record_download`, `black_record_post_view`, `black_storybook_record_book_view`, `black_storybook_record_story_view`, `black_submit_opportunity_response`.

## Source SQL files present in the archive

- `supabase/BLACK_DATABASE_RESET_AND_REBUILD.sql`
- `supabase/migrations/202612040001_black_production_foundation.sql`
- `supabase/migrations/202612150001_black_storybook.sql`
- `supabase/migrations/202612150002_black_story_analytics.sql`
- `supabase/migrations/202612150003_black_feed_impressions.sql`
- `supabase/migrations/202612151001_black_status_stories.sql`

The source archive does not contain SQL definitions for every RPC or all live table columns. In particular, the admin RPC implementations and some release/review/notification/verification columns are not fully specified by the supplied migrations; frontend call sites were used to derive missing contract fields. The new migrations add the observed fields, but exact legacy semantics still require a read-only live catalog/function export.

## Important compatibility observations

- Frontend `post_reposts` writes `quote_content`; the new schema adds this column.
- Frontend verification requests use category, public/legal name, organization, website/evidence URLs, explanation, status and reviewer note; the new schema adds these fields.
- Notification preferences expose `push_enabled`, `in_app_enabled` and `categories`; these fields are added while retaining the original JSON preferences field.
- Push tokens are encrypted in the new backend instead of storing raw device tokens as the frontend did. The future API adapter must call the new device-registration endpoint.
- Media upload/access changes from direct Supabase Storage calls to authenticated presigned S3-compatible upload and download URLs.
- Auth changes from Supabase Auth to BLACK-owned Argon2id passwords, email OTP and refresh-token sessions. Existing Supabase Auth users need a carefully designed migration/reset strategy; their password hashes cannot simply be copied into this schema without verifying the original hash format and security properties.
