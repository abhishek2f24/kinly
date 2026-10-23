# Kinly: Family Planner & Calendar

Kinly is a shared family organizer app built with Flutter and Supabase.
Families create (or join, via invite code) a shared space where members can
coordinate tasks, shopping, expenses, and a calendar together in real time.

## Features

- **Family & invites** — create a family or join one with a 6-character
  invite code; each family has multiple members with roles (admin/adult/child).
- **Family & Profile settings** — view/share the invite code, see all
  members with color-coded avatars, change your display name, sign out, or
  leave the family.
- **Tasks** — assign tasks to family members, set due dates and priority,
  and mark recurring tasks (daily/weekly/monthly). Completing a recurring
  task automatically creates the next occurrence while keeping the completed
  one for history.
- **Shopping list** — categorized shopping items with quantity and estimated
  price; tracks who purchased each item.
- **Expenses** — log shared expenses with equal or custom splits, see each
  member's net balance against the family pool, and get "Settle up"
  suggestions (minimal pairwise payments to zero out balances), shareable as
  plain text.
- **Calendar** — month/Today/Week views, events color-coded by participating
  member(s), a member filter, and per-event reminders (None/15 min/1 hour/1
  day before).
- **Event coordination hub** — event detail includes a realtime discussion
  thread and event-linked checklist items for packing lists, permission slips,
  calls, errands, and day-of prep.
- **Calendar-first navigation & search** — the app opens around the shared
  calendar, with universal search across events, tasks, shopping, and expenses.
- All lists use realtime Supabase streams, so changes sync live across
  everyone in the family. Deleting a task/item/expense/event shows an "Undo"
  snackbar for a few seconds before the delete is actually applied.

## Setup

1. Install dependencies:

   ```sh
   flutter pub get
   ```

2. Create a Supabase project and apply the SQL migrations in
   `supabase/migrations/` **in order** (via the Supabase SQL editor, or the
   Supabase CLI's `supabase db push`):
   - `0001_init.sql` — base schema (families, members, tasks, shopping
     items, expenses, calendar events, RLS policies).
   - `0002_v2_foundation.sql` — member colors, calendar event participants
     and reminders, and the "leave family" RLS policy.
   - `0003_comments_and_activity.sql` — event comments and family activity
     feed.
   - `0004_event_checklists.sql` — event-linked checklist items.

3. Grab your project's URL and anon/publishable key from the Supabase
   dashboard (Project Settings → API), then run the app passing them as
   `--dart-define` values:

   ```sh
   flutter run \
     --dart-define=SUPABASE_URL=https://your-project.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=your-anon-key
   ```

   If these are omitted, the app shows a friendly "Supabase not configured"
   screen instead of crashing on launch — including in **release APK/AAB
   builds**, since `flutter build apk`/`flutter build appbundle` need the
   same `--dart-define` flags as `flutter run`. To avoid forgetting this for
   release builds, copy `dart_defines.json` (gitignored, not committed) with
   the real values and build with:

   ```sh
   flutter build apk --release --dart-define-from-file=dart_defines.json
   ```

## Running tests

```sh
flutter test
```

Tests are pure/unit (no live Supabase calls): net-balance and settlement
calculations, task recurrence date math, and invite-code normalization.
