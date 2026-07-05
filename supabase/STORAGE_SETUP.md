# Storage setup: family-avatars bucket

Manual one-time setup in the Supabase Dashboard for member profile photos.

## 1. Create the bucket

Storage → New bucket

- Name: `family-avatars`
- Public bucket: **ON**

## 2. Add policies

Storage → Policies → `family-avatars` → New policy

**INSERT policy** (upload) — restrict each user to their own folder:

- Policy name: `Users can upload their own avatar`
- Allowed operation: `INSERT`
- Target roles: `authenticated`
- WITH CHECK expression:
  ```sql
  auth.uid()::text = (storage.foldername(name))[1]
  ```

**UPDATE policy** (re-upload / overwrite via `upsert: true`):

- Policy name: `Users can update their own avatar`
- Allowed operation: `UPDATE`
- Target roles: `authenticated`
- USING expression:
  ```sql
  auth.uid()::text = (storage.foldername(name))[1]
  ```

No SELECT policy is needed since the bucket is public (anyone can read via the public URL).

## Expected object path

Each user's avatar is uploaded to:

```
family-avatars/{user_id}/avatar.jpg
```

where `{user_id}` is `auth.uid()` of the uploading user, matching the folder-scoped policies above.
