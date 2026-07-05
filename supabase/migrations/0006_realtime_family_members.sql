-- Bug fix: family_members list was fetched via a one-shot query, so existing
-- members had to restart the app to see someone who just joined via invite
-- code. family_members was never added to the supabase_realtime publication
-- (unlike tasks, shopping_items, expenses, calendar_events, event_comments,
-- and activity_log), so no realtime stream could pick up inserts. Add it.

alter publication supabase_realtime add table family_members;
