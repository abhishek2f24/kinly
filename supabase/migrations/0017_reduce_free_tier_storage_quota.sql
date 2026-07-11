-- The original free-tier cap (500MB photos + 500MB documents per family)
-- was set without accounting for Supabase's own Free plan storage limit:
-- 1GB TOTAL across every bucket, for the whole project, not per family.
-- A single free-tier family maxing out the old allowance would have
-- consumed the entire platform's storage. Lowered to 15MB per family per
-- bucket (30MB combined) so the free plan can sustain roughly 30+ families
-- even in a worst case where everyone maxes out, and far more in the
-- realistic case where most don't. Raise this once Supabase is upgraded to
-- a paid plan (planned once premium subscription revenue funds it).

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

  if total_bytes + new.file_size_bytes > 15 * 1024 * 1024 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 15MB of photo storage per family. Upgrade to Family plan for more space.';
  end if;

  return new;
end;
$$;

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

  if total_bytes + new.file_size_bytes > 15 * 1024 * 1024 then
    raise exception 'FREE_PLAN_LIMIT: Free plan allows up to 15MB of document storage per family. Upgrade to Family plan for more space.';
  end if;

  return new;
end;
$$;
