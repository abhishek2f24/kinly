# notify-on-activity

Supabase Edge Function that sends an FCM push notification to every family
member (except the actor) when a new row lands in `activity_log`.

## Setup

1. Set the required secrets (project-wide, via the Supabase CLI):

   ```sh
   supabase secrets set FIREBASE_PROJECT_ID=your-firebase-project-id FIREBASE_SERVICE_ACCOUNT_JSON='{"type":"service_account", ...paste the full JSON as one line...}'
   ```

   `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` do not need to be set manually
   -- they're auto-injected into every Edge Function by the platform.

2. Deploy the function:

   ```sh
   supabase functions deploy notify-on-activity
   ```

3. Edit `supabase/migrations/0007_activity_notify_webhook.sql` and replace the
   `<project-ref>` placeholder in the function URL with this project's actual
   ref before applying the migration (`supabase db push` or your normal
   migration flow). Without this edit the trigger will fire but the HTTP call
   will fail (wrong host).

## Notes

- `notification_preferences.activity_type` is keyed by the exact
  `activity_log.action_type` string (e.g. `task_created`), matching how the
  Flutter app's notification settings screen reads/writes preferences --
  no category grouping happens at the database layer.
- Notification model is opt-out: a user with no `notification_preferences`
  row for an action type is notified by default; only an explicit
  `enabled = false` row suppresses it.
- A user's own actions never trigger a notification back to themselves.
