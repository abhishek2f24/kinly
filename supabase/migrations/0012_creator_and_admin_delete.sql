-- Adds a `created_by` column to tasks/shopping_items (calendar_events and
-- moments already have one) and an `is_family_admin` helper, then tightens
-- delete policies on tasks/shopping_items/bills/calendar_events so that only
-- the creator of an item (or a family admin) can delete it — instead of any
-- family member being able to delete anyone else's task/list item.
-- Rows created before this migration have `created_by = null`, which is
-- treated as deletable-by-anyone (legacy fallback), matching the existing
-- calendar_events policy's behavior.

alter table tasks add column if not exists created_by uuid references family_members(id) on delete set null;
alter table shopping_items add column if not exists created_by uuid references family_members(id) on delete set null;

create or replace function is_family_admin(fid uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from family_members
    where family_id = fid and user_id = auth.uid() and role = 'admin'
  );
$$;

drop policy if exists "tasks_delete_family" on tasks;
create policy "tasks_delete_creator_or_admin" on tasks
  for delete using (
    family_id in (select my_family_ids())
    and (
      created_by is null
      or created_by in (select id from family_members where user_id = auth.uid())
      or is_family_admin(family_id)
    )
  );

drop policy if exists "shopping_items_delete_family" on shopping_items;
create policy "shopping_items_delete_creator_or_admin" on shopping_items
  for delete using (
    family_id in (select my_family_ids())
    and (
      created_by is null
      or created_by in (select id from family_members where user_id = auth.uid())
      or is_family_admin(family_id)
    )
  );

drop policy if exists "bills_delete_own_or_family" on bills;
create policy "bills_delete_own_or_family_or_admin" on bills
  for delete using (
    family_id in (select my_family_ids())
    and (
      visibility = 'family'
      or user_id = auth.uid()
      or is_family_admin(family_id)
    )
  );

drop policy if exists "calendar_events_delete_family" on calendar_events;
create policy "calendar_events_delete_creator_or_admin" on calendar_events
  for delete using (
    family_id in (select my_family_ids())
    and (
      created_by is null
      or created_by in (select id from family_members where user_id = auth.uid())
      or is_family_admin(family_id)
    )
  );
