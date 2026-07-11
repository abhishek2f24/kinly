-- Documents (idempotently — every statement is safe to run against a
-- database that already has these objects, which this production database
-- does) the schema that previously existed only as untracked production
-- drift: bills, bill_payments, moments, photos, documents, the photo/doc
-- quota triggers, and calendar_events.created_by. After this migration, a
-- fresh `supabase db reset` reproduces the actual current schema.

-- ---------- bills ----------
create table if not exists bills (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  user_id uuid references auth.users(id) on delete set null,
  title text not null,
  amount numeric not null,
  due_date date not null,
  recurrence text not null default 'none',
  visibility text not null default 'family',
  created_at timestamptz not null default now()
);
alter table bills enable row level security;

drop policy if exists "bills_select_family" on bills;
create policy "bills_select_family" on bills
  for select using (
    family_id in (select my_family_ids())
    and (visibility = 'family' or user_id = auth.uid())
  );

drop policy if exists "bills_insert_family" on bills;
create policy "bills_insert_family" on bills
  for insert with check (family_id in (select my_family_ids()));

drop policy if exists "bills_update_own_or_family" on bills;
create policy "bills_update_own_or_family" on bills
  for update using (
    family_id in (select my_family_ids())
    and (visibility = 'family' or user_id = auth.uid())
  );

drop policy if exists "bills_delete_own_or_family_or_admin" on bills;
create policy "bills_delete_own_or_family_or_admin" on bills
  for delete using (
    family_id in (select my_family_ids())
    and (visibility = 'family' or user_id = auth.uid() or is_family_admin(family_id))
  );

-- ---------- bill_payments ----------
create table if not exists bill_payments (
  id uuid primary key default gen_random_uuid(),
  bill_id uuid references bills(id) on delete set null,
  family_id uuid not null references families(id) on delete cascade,
  title text not null,
  amount numeric not null,
  paid_by uuid references family_members(id) on delete set null,
  paid_at timestamptz not null default now()
);
alter table bill_payments enable row level security;

drop policy if exists "bill_payments_select_family" on bill_payments;
create policy "bill_payments_select_family" on bill_payments
  for select using (family_id in (select my_family_ids()));

drop policy if exists "bill_payments_insert_family" on bill_payments;
create policy "bill_payments_insert_family" on bill_payments
  for insert with check (family_id in (select my_family_ids()));

-- ---------- moments ----------
create table if not exists moments (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  title text not null,
  icon text not null default '🎉',
  target_date date not null,
  recurring boolean not null default false,
  created_by uuid references family_members(id) on delete set null,
  tagged_member_id uuid references family_members(id) on delete set null,
  custom_message text,
  created_at timestamptz not null default now()
);
alter table moments enable row level security;

drop policy if exists "moments_select_family" on moments;
create policy "moments_select_family" on moments
  for select using (family_id in (select my_family_ids()));

drop policy if exists "moments_insert_family" on moments;
create policy "moments_insert_family" on moments
  for insert with check (family_id in (select my_family_ids()));

drop policy if exists "moments_update_family" on moments;
create policy "moments_update_family" on moments
  for update using (family_id in (select my_family_ids()));

drop policy if exists "moments_delete_creator_or_admin" on moments;
create policy "moments_delete_creator_or_admin" on moments
  for delete using (
    family_id in (select my_family_ids())
    and (
      created_by is null
      or created_by in (select id from family_members where user_id = auth.uid())
      or is_family_admin(family_id)
    )
  );

-- ---------- photos / documents ----------
create table if not exists photos (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  uploader_id uuid references family_members(id) on delete set null,
  storage_path text not null,
  caption text,
  file_size_bytes bigint not null default 0,
  created_at timestamptz not null default now()
);
alter table photos enable row level security;

drop policy if exists "photos_select_family" on photos;
create policy "photos_select_family" on photos
  for select using (family_id in (select my_family_ids()));

drop policy if exists "photos_insert_family" on photos;
create policy "photos_insert_family" on photos
  for insert with check (family_id in (select my_family_ids()));

drop policy if exists "photos_delete_family" on photos;
create policy "photos_delete_family" on photos
  for delete using (family_id in (select my_family_ids()));

create table if not exists documents (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  uploader_id uuid references family_members(id) on delete set null,
  storage_path text not null,
  file_name text not null,
  file_type text,
  theme text not null default 'other',
  visibility text not null default 'family',
  file_size_bytes bigint not null default 0,
  created_at timestamptz not null default now()
);
alter table documents enable row level security;

drop policy if exists "documents_select_family" on documents;
create policy "documents_select_family" on documents
  for select using (family_id in (select my_family_ids()));

drop policy if exists "documents_insert_family" on documents;
create policy "documents_insert_family" on documents
  for insert with check (family_id in (select my_family_ids()));

drop policy if exists "documents_delete_family" on documents;
create policy "documents_delete_family" on documents
  for delete using (family_id in (select my_family_ids()));

-- ---------- free-tier photo/document quotas ----------
create or replace function family_is_premium(fid uuid)
returns boolean
language sql
stable
security definer
as $$
  select exists (
    select 1 from public.subscriptions
    where family_id = fid
      and tier = 'family'
      and status = 'active'
      and expires_at > now()
  );
$$;

create or replace function enforce_photo_quota()
returns trigger
language plpgsql
security definer
as $$
declare
  photo_count int;
  total_bytes bigint;
begin
  if family_is_premium(new.family_id) then
    return new;
  end if;

  select count(*), coalesce(sum(file_size_bytes), 0)
    into photo_count, total_bytes
    from public.photos
    where family_id = new.family_id;

  if photo_count >= 20 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 20 photos per family. Upgrade to Family plan for unlimited photos.';
  end if;

  if total_bytes + new.file_size_bytes > 500 * 1024 * 1024 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 500MB of photo storage per family. Upgrade to Family plan for more space.';
  end if;

  return new;
end;
$$;

drop trigger if exists on_photos_insert_quota on photos;
create trigger on_photos_insert_quota
  before insert on photos
  for each row
  execute function enforce_photo_quota();

create or replace function enforce_document_quota()
returns trigger
language plpgsql
security definer
as $$
declare
  doc_count int;
  total_bytes bigint;
begin
  if family_is_premium(new.family_id) then
    return new;
  end if;

  select count(*), coalesce(sum(file_size_bytes), 0)
    into doc_count, total_bytes
    from public.documents
    where family_id = new.family_id;

  if doc_count >= 20 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 20 documents per family. Upgrade to Family plan for unlimited documents.';
  end if;

  if total_bytes + new.file_size_bytes > 500 * 1024 * 1024 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 500MB of document storage per family. Upgrade to Family plan for more space.';
  end if;

  return new;
end;
$$;

drop trigger if exists on_documents_insert_quota on documents;
create trigger on_documents_insert_quota
  before insert on documents
  for each row
  execute function enforce_document_quota();

-- ---------- calendar_events.created_by ----------
-- Already exists in production (added out-of-band); documented here for
-- reproducibility. calendar_events_delete_creator_or_admin already covers
-- it (see migration 0012).
alter table calendar_events add column if not exists created_by uuid references family_members(id) on delete set null;
