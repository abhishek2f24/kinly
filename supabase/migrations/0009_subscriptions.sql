-- Ad-free entitlement: a `subscriptions` row grants ad-free status either to
-- a single user (tier = 'personal') or to an entire family (tier = 'family',
-- checked against every member's family_id). Populated once Play Billing
-- product IDs exist and purchases are verified server-side (e.g. via an Edge
-- Function handling Play real-time developer notifications) -- this
-- migration only lays down the schema/RLS so the client-side entitlement
-- check (see lib/features/monetization/data/subscription_repository.dart)
-- has something to query against.
--
-- Table names double-checked against 0001_init.sql: `families` (id) and
-- `family_members` (family_id, user_id).

create table if not exists subscriptions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete cascade,
  family_id uuid references families (id) on delete cascade,
  tier text not null check (tier in ('personal', 'family')),
  status text not null check (status in ('active', 'expired', 'cancelled')),
  play_purchase_token text,
  expires_at timestamptz not null,
  created_at timestamptz not null default now()
);

alter table subscriptions enable row level security;

-- Reuses my_family_ids() from 0001_init.sql (security definer, avoids RLS
-- recursion through family_members) instead of a duplicate subquery.
create policy "Users view their own or their family's subscriptions" on subscriptions
  for select using (
    auth.uid() = user_id
    or family_id in (select my_family_ids())
  );
