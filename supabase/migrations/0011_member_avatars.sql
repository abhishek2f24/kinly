-- Adds profile photo support for family members. Storage bucket/policies
-- for the actual image files are set up manually in the Supabase Dashboard
-- (see supabase/STORAGE_SETUP.md) rather than via migration, matching this
-- repo's existing pattern of not managing storage.buckets/objects in SQL.

alter table family_members add column if not exists avatar_url text;
