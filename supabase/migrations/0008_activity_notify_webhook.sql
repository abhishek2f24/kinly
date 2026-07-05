-- Wires up a Postgres trigger so every insert into `activity_log` (see
-- supabase/migrations/0003_comments_and_activity.sql) triggers the
-- notify-on-activity Edge Function, which pushes FCM notifications to the
-- rest of the family.
--
-- Originally written against `supabase_functions.http_request`, the
-- Dashboard-managed Database Webhooks helper -- but that schema isn't
-- provisioned on this project (it's only auto-created when a webhook is
-- first configured via Database > Webhooks in the Dashboard UI). Switched to
-- the `pg_net` extension instead, which ships on all hosted Supabase
-- projects and needs no Dashboard setup: `extensions.http_post` fires the
-- async HTTP call directly from a plpgsql trigger function.
--
-- Function URL is hardcoded to this project's ref (thsitwcdpfpoxefbycfs) --
-- if this project is ever cloned/forked, update the URL below to match.

create extension if not exists pg_net with schema extensions;

create or replace function notify_activity_webhook()
returns trigger
language plpgsql
security definer
as $$
begin
  perform extensions.http_post(
    url := 'https://thsitwcdpfpoxefbycfs.supabase.co/functions/v1/notify-on-activity',
    headers := '{"Content-Type": "application/json"}'::jsonb,
    body := jsonb_build_object(
      'type', 'INSERT',
      'table', 'activity_log',
      'schema', 'public',
      'record', to_jsonb(new),
      'old_record', null
    )
  );
  return new;
end;
$$;

create trigger on_activity_log_insert
  after insert on activity_log
  for each row
  execute function notify_activity_webhook();
