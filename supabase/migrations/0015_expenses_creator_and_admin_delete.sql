-- Tightens expenses delete the same way 0012 did for tasks/shopping/bills/
-- calendar_events: creator-or-admin only (legacy null rows stay deletable
-- by anyone).

alter table expenses add column if not exists created_by uuid references family_members(id) on delete set null;

drop policy if exists "expenses_delete_family" on expenses;
create policy "expenses_delete_creator_or_admin" on expenses
  for delete using (
    family_id in (select my_family_ids())
    and (
      created_by is null
      or created_by in (select id from family_members where user_id = auth.uid())
      or is_family_admin(family_id)
    )
  );
