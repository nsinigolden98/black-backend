-- READ-ONLY inventory for the existing Supabase project. Safe to run in SQL Editor.
-- Do not run reset scripts or write/update/delete statements during this inspection.

-- 1) Actual tables and columns in the live project.
SELECT table_schema, table_name, ordinal_position, column_name, data_type, udt_name,
       is_nullable, column_default
FROM information_schema.columns
WHERE table_schema IN ('public','auth','storage')
ORDER BY table_schema, table_name, ordinal_position;

-- 2) All public RPC signatures and exact SQL definitions.
SELECT n.nspname AS schema_name, p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid) AS return_type,
       pg_get_functiondef(p.oid) AS definition
FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
WHERE n.nspname='public'
ORDER BY p.proname, arguments;

-- 3) Triggers and their definitions.
SELECT event_object_schema, event_object_table, trigger_name,
       action_timing, event_manipulation, action_statement
FROM information_schema.triggers
WHERE event_object_schema IN ('public','auth','storage')
ORDER BY event_object_schema,event_object_table,trigger_name;

-- 4) Row-level security policies (policy expressions are important to preserve).
SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname IN ('public','storage')
ORDER BY schemaname,tablename,policyname;

-- 5) Storage buckets and object counts. This does not expose object contents.
SELECT b.id AS bucket_id,b.name,b.public,b.file_size_limit,b.allowed_mime_types,
       count(o.id) AS object_count
FROM storage.buckets b LEFT JOIN storage.objects o ON o.bucket_id=b.id
GROUP BY b.id,b.name,b.public,b.file_size_limit,b.allowed_mime_types
ORDER BY b.id;

-- 6) Auth account state summary only; never export access tokens or recovery tokens.
SELECT count(*) AS auth_user_count,
       count(*) FILTER (WHERE email_confirmed_at IS NOT NULL) AS verified_user_count,
       count(*) FILTER (WHERE banned_until IS NOT NULL AND banned_until>now()) AS currently_banned_count,
       min(created_at) AS oldest_account,max(created_at) AS newest_account
FROM auth.users;

-- 7) Extensions and approximate table sizes for capacity planning.
SELECT extname,extversion FROM pg_extension ORDER BY extname;
SELECT schemaname,relname,n_live_tup,pg_total_relation_size(relid) AS total_bytes
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC;
