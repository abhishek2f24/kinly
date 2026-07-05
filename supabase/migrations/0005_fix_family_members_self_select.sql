-- Bug fix: family_members_select_same_family only allowed seeing rows for
-- families you already belong to (via my_family_ids(), which queries
-- family_members itself). This made INSERT ... RETURNING on your own first
-- membership row (creating/joining a family) fail with a 42501 RLS error,
-- because Postgres checks the newly-inserted row against the SELECT policy
-- for the RETURNING clause, and the self-referential my_family_ids() lookup
-- can't see the row still being inserted in the same statement.
--
-- Fix: a user can always see their own membership row, unconditionally.

drop policy "family_members_select_same_family" on family_members;

create policy "family_members_select_same_family" on family_members
  for select using (user_id = auth.uid() or family_id in (select my_family_ids()));
