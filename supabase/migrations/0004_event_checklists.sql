-- Event-linked checklist items turn a calendar entry into a lightweight
-- coordination hub for school events, travel, appointments, and chores.

create table event_checklist_items (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  event_id uuid not null references calendar_events (id) on delete cascade,
  title text not null,
  assignee_id uuid references family_members (id) on delete set null,
  is_complete boolean not null default false,
  created_at timestamptz not null default now()
);

alter table event_checklist_items enable row level security;
create index idx_event_checklist_items_event on event_checklist_items (event_id, created_at);

create policy "event_checklist_items_select_family" on event_checklist_items
  for select using (family_id in (select my_family_ids()));

create policy "event_checklist_items_insert_family" on event_checklist_items
  for insert with check (family_id in (select my_family_ids()));

create policy "event_checklist_items_update_family" on event_checklist_items
  for update using (family_id in (select my_family_ids()));

create policy "event_checklist_items_delete_family" on event_checklist_items
  for delete using (family_id in (select my_family_ids()));

alter publication supabase_realtime add table event_checklist_items;
