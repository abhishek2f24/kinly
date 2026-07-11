-- A tiny public, read-only key/value table so the app can check "is a
-- newer version available" on launch without needing a Play Store scraping
-- API. `latest_version` should be bumped manually (or via CI) each time a
-- new build is published to the Play Store.

create table app_config (
  key text primary key,
  value text not null,
  updated_at timestamptz not null default now()
);

alter table app_config enable row level security;

create policy "app_config_select_all" on app_config
  for select using (true);

insert into app_config (key, value) values
  ('latest_version', '0.0.2'),
  ('latest_build_number', '2'),
  -- Set to true to force an "update required" (non-dismissible) prompt
  -- instead of a dismissible "update available" banner, e.g. for a
  -- critical security fix.
  ('force_update_below_build', '0');
