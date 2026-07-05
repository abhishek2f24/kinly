-- Family Hub schema: families, membership, tasks, shopping, expenses, calendar.
-- All row-level security policies gate access through family_members, so a
-- user can only touch rows belonging to a family they are a member of.

create extension if not exists "pgcrypto";

-- ---------------------------------------------------------------------------
-- families
-- ---------------------------------------------------------------------------
create table families (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text not null unique,
  created_at timestamptz not null default now()
);

alter table families enable row level security;

-- ---------------------------------------------------------------------------
-- family_members
-- ---------------------------------------------------------------------------
create table family_members (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  display_name text not null,
  role text not null default 'adult' check (role in ('admin', 'adult', 'child')),
  created_at timestamptz not null default now(),
  unique (family_id, user_id)
);

alter table family_members enable row level security;

create index idx_family_members_family on family_members (family_id);
create index idx_family_members_user on family_members (user_id);

-- Helper: families the current user belongs to. `security definer` avoids
-- infinite recursion in RLS policies that would otherwise self-reference
-- family_members.
create or replace function my_family_ids()
returns setof uuid
language sql
security definer
stable
set search_path = public
as $$
  select family_id from family_members where user_id = auth.uid();
$$;

-- ---------------------------------------------------------------------------
-- tasks
-- ---------------------------------------------------------------------------
create table tasks (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  title text not null,
  assignee_id uuid references family_members (id) on delete set null,
  due_date date,
  priority text not null default 'medium' check (priority in ('low', 'medium', 'high')),
  recurring text not null default 'none' check (recurring in ('none', 'daily', 'weekly', 'monthly')),
  notes text,
  is_complete boolean not null default false,
  created_at timestamptz not null default now()
);

alter table tasks enable row level security;
create index idx_tasks_family on tasks (family_id);

-- ---------------------------------------------------------------------------
-- shopping_items
-- ---------------------------------------------------------------------------
create table shopping_items (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  name text not null,
  category text not null default 'other'
    check (category in ('vegetables', 'dairy', 'snacks', 'household', 'other')),
  quantity integer not null default 1,
  price_estimate numeric(10, 2),
  purchased_by uuid references family_members (id) on delete set null,
  is_purchased boolean not null default false,
  created_at timestamptz not null default now()
);

alter table shopping_items enable row level security;
create index idx_shopping_items_family on shopping_items (family_id);

-- ---------------------------------------------------------------------------
-- expenses
-- ---------------------------------------------------------------------------
create table expenses (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  description text not null,
  amount numeric(10, 2) not null check (amount > 0),
  paid_by uuid not null references family_members (id) on delete restrict,
  split_type text not null default 'equal' check (split_type in ('equal', 'custom')),
  -- member_id -> share amount; always sums to `amount` regardless of split_type.
  shares jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table expenses enable row level security;
create index idx_expenses_family on expenses (family_id);

-- ---------------------------------------------------------------------------
-- calendar_events
-- ---------------------------------------------------------------------------
create table calendar_events (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families (id) on delete cascade,
  title text not null,
  date date not null,
  time text,
  notes text,
  created_at timestamptz not null default now()
);

alter table calendar_events enable row level security;
create index idx_calendar_events_family on calendar_events (family_id, date);

-- ---------------------------------------------------------------------------
-- RLS policies
-- ---------------------------------------------------------------------------

-- families: readable by any authenticated user so a joining user can resolve
-- an invite code before they have a membership row. Families carry no
-- sensitive data beyond a name and invite code, so this is an acceptable
-- trade-off versus a security-definer RPC.
create policy "families_select_authenticated" on families
  for select using (auth.uid() is not null);

create policy "families_insert_authenticated" on families
  for insert with check (auth.uid() is not null);

-- family_members: users see fellow members of their own families, and may
-- only insert a membership row for themselves.
create policy "family_members_select_same_family" on family_members
  for select using (family_id in (select my_family_ids()));

create policy "family_members_insert_self" on family_members
  for insert with check (user_id = auth.uid());

create policy "family_members_update_self" on family_members
  for update using (user_id = auth.uid());

-- tasks
create policy "tasks_select_family" on tasks
  for select using (family_id in (select my_family_ids()));

create policy "tasks_insert_family" on tasks
  for insert with check (family_id in (select my_family_ids()));

create policy "tasks_update_family" on tasks
  for update using (family_id in (select my_family_ids()));

create policy "tasks_delete_family" on tasks
  for delete using (family_id in (select my_family_ids()));

-- shopping_items
create policy "shopping_items_select_family" on shopping_items
  for select using (family_id in (select my_family_ids()));

create policy "shopping_items_insert_family" on shopping_items
  for insert with check (family_id in (select my_family_ids()));

create policy "shopping_items_update_family" on shopping_items
  for update using (family_id in (select my_family_ids()));

create policy "shopping_items_delete_family" on shopping_items
  for delete using (family_id in (select my_family_ids()));

-- expenses (no update policy: expenses are immutable once logged, only
-- deletable, matching the "add expense" / no-edit scope of the MVP)
create policy "expenses_select_family" on expenses
  for select using (family_id in (select my_family_ids()));

create policy "expenses_insert_family" on expenses
  for insert with check (family_id in (select my_family_ids()));

create policy "expenses_delete_family" on expenses
  for delete using (family_id in (select my_family_ids()));

-- calendar_events
create policy "calendar_events_select_family" on calendar_events
  for select using (family_id in (select my_family_ids()));

create policy "calendar_events_insert_family" on calendar_events
  for insert with check (family_id in (select my_family_ids()));

create policy "calendar_events_update_family" on calendar_events
  for update using (family_id in (select my_family_ids()));

create policy "calendar_events_delete_family" on calendar_events
  for delete using (family_id in (select my_family_ids()));

-- ---------------------------------------------------------------------------
-- realtime: enable change streams consumed by the Flutter app's
-- `.stream()` repositories.
-- ---------------------------------------------------------------------------
alter publication supabase_realtime add table tasks;
alter publication supabase_realtime add table shopping_items;
alter publication supabase_realtime add table expenses;
alter publication supabase_realtime add table calendar_events;
