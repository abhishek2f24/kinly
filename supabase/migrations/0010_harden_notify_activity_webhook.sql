-- Hardens notify_activity_webhook() (see 0008_activity_notify_webhook.sql)
-- per Supabase's security advisor: SECURITY DEFINER functions in the public
-- schema are otherwise callable directly via PostgREST RPC
-- (/rest/v1/rpc/notify_activity_webhook) by anon/authenticated roles, and
-- without an explicit search_path are vulnerable to search_path hijacking.
-- This function should only ever fire as an AFTER INSERT trigger on
-- activity_log -- trigger firing does not require EXECUTE grants on the
-- function for the row-writing role, so revoking public execute here has no
-- effect on the trigger continuing to work.

alter function notify_activity_webhook() set search_path = '';

revoke execute on function notify_activity_webhook() from public;
revoke execute on function notify_activity_webhook() from anon;
revoke execute on function notify_activity_webhook() from authenticated;
