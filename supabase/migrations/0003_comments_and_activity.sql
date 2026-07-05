-- Event comments (chat-lite per calendar event) and a lightweight family activity feed.

create table event_comments (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  event_id uuid not null references calendar_events (id) on delete cascade,
  author_member_id uuid not null references family_members (id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now()
);

alter table event_comments enable row level security;
create index idx_event_comments_event on event_comments (event_id, created_at);

create policy "event_comments_select_family" on event_comments
  for select using (family_id in (select my_family_ids()));

create policy "event_comments_insert_family" on event_comments
  for insert with check (family_id in (select my_family_ids()));

create policy "event_comments_delete_own" on event_comments
  for delete using (author_member_id in (
    select id from family_members where user_id = auth.uid()
  ));

alter publication supabase_realtime add table event_comments;

-- Activity feed: one row per notable family action, written client-side at
-- the point of mutation (no DB triggers, matching this app's existing
-- app-writes-directly pattern).
create table activity_log (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  actor_member_id uuid references family_members (id) on delete set null,
  action_type text not null check (action_type in (
    'task_created', 'task_completed',
    'shopping_added', 'shopping_purchased',
    'expense_added',
    'event_created', 'event_updated', 'event_comment_added'
  )),
  summary text not null,
  created_at timestamptz not null default now()
);

alter table activity_log enable row level security;
create index idx_activity_log_family on activity_log (family_id, created_at desc);

create policy "activity_log_select_family" on activity_log
  for select using (family_id in (select my_family_ids()));

create policy "activity_log_insert_family" on activity_log
  for insert with check (family_id in (select my_family_ids()));

alter publication supabase_realtime add table activity_log;
