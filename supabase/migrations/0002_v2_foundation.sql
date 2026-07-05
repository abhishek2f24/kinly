-- Member color for calendar coding, event participants + reminder, leave-family support.

alter table family_members add column color text not null default '#009688';

alter table calendar_events add column member_ids uuid[] not null default '{}'::uuid[];
alter table calendar_events add column reminder_minutes_before integer;

-- Allow a member to remove their own membership row (leave family).
create policy "family_members_delete_self" on family_members
  for delete using (user_id = auth.uid());
