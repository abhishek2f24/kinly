-- Push notification infrastructure: per-device FCM tokens and per-user,
-- per-activity-type notification toggles. Tokens are registered client-side
-- from FcmService right after sign-in and removed on sign-out, matching this
-- app's existing app-writes-directly pattern (no DB triggers).

create table device_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  fcm_token text not null unique,
  updated_at timestamptz not null default now()
);

alter table device_tokens enable row level security;
create index idx_device_tokens_user on device_tokens (user_id);

create policy "device_tokens_all_own" on device_tokens
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- One row per (user, activity type) the user has explicitly toggled off;
-- defaults to enabled when no row exists, so the app only needs to insert
-- rows for types the user has turned off.
create table notification_preferences (
  user_id uuid not null references auth.users (id) on delete cascade,
  activity_type text not null,
  enabled boolean not null default true,
  primary key (user_id, activity_type)
);

alter table notification_preferences enable row level security;

create policy "notification_preferences_all_own" on notification_preferences
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
