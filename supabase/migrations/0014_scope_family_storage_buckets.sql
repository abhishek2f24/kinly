-- NOT YET APPLIED. Ready to run once you confirm.
--
-- family_photos_select / family_documents_select (and their _delete/_insert
-- twins) only checked `bucket_id`, with no family-membership scoping at
-- all -- any signed-in user of the app could read, overwrite, or delete any
-- other family's photos/documents in these buckets. Objects are stored
-- under `{family_id}/{uuid}.ext`, so scope by matching the first path
-- segment against the caller's own family_id(s).

drop policy if exists "family_photos_select" on storage.objects;
create policy "family_photos_select" on storage.objects
  for select using (
    bucket_id = 'family-photos'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );

drop policy if exists "family_photos_delete" on storage.objects;
create policy "family_photos_delete" on storage.objects
  for delete using (
    bucket_id = 'family-photos'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );

drop policy if exists "family_photos_insert" on storage.objects;
create policy "family_photos_insert" on storage.objects
  for insert with check (
    bucket_id = 'family-photos'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );

drop policy if exists "family_documents_select" on storage.objects;
create policy "family_documents_select" on storage.objects
  for select using (
    bucket_id = 'family-documents'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );

drop policy if exists "family_documents_delete" on storage.objects;
create policy "family_documents_delete" on storage.objects
  for delete using (
    bucket_id = 'family-documents'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );

drop policy if exists "family_documents_insert" on storage.objects;
create policy "family_documents_insert" on storage.objects
  for insert with check (
    bucket_id = 'family-documents'
    and (storage.foldername(name))[1]::uuid in (select my_family_ids())
  );
