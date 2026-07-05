// notify-on-activity
//
// Supabase Edge Function that sends an FCM push notification to every family
// member (except the actor) whenever a new row is inserted into `activity_log`.
//
// Trigger source: a Supabase Database Webhook (configured via SQL trigger in
// supabase/migrations/0007_activity_notify_webhook.sql, or alternatively via
// the Dashboard's Database > Webhooks UI) that fires AFTER INSERT ON
// activity_log and POSTs to this function's URL.
//
// Payload shape sent by Supabase DB Webhooks:
//   { type: 'INSERT', table: 'activity_log', schema: 'public', record: {...}, old_record: null }
//
// Schema this function depends on (verified against supabase/migrations):
//   - activity_log(family_id uuid, actor_member_id uuid, action_type text, summary text, created_at timestamptz)
//       (see supabase/migrations/0002_v2_foundation.sql, 0003_comments_and_activity.sql)
//   - family_members(id uuid, family_id uuid, user_id uuid references auth.users)
//       (see supabase/migrations/0001_init.sql)
//   - device_tokens(user_id uuid, fcm_token text unique, updated_at) -- added by a concurrent migration
//   - notification_preferences(user_id uuid, activity_type text, enabled boolean, primary key (user_id, activity_type))
//       -- added by a concurrent migration
//
// Required secrets (set via `supabase secrets set`, see README.md in this folder):
//   FIREBASE_PROJECT_ID           - the Firebase project id backing FCM
//   FIREBASE_SERVICE_ACCOUNT_JSON - full service account JSON, as a single-line string
//
// Auto-injected by the Supabase platform into every Edge Function (no need to set):
//   SUPABASE_URL
//   SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { GoogleAuth } from "npm:google-auth-library@9";

// -----------------------------------------------------------------------------
// activity_log.action_type -> notification_preferences.activity_type.
//
// Confirmed against lib/features/notifications/presentation/notification_providers.dart
// and notification_preferences_repository.dart: although the UI groups
// action types into categories (events/tasks/shopping/expenses) for display,
// reads and writes to `notification_preferences` are always keyed by the
// exact per-action snake_case string (e.g. 'task_created',
// 'event_comment_added') via `activityActionTypeToString(type)` -- NOT by
// the coarser category key. So no mapping is needed: `action_type` from the
// activity_log row is used as-is against `notification_preferences.activity_type`.
// -----------------------------------------------------------------------------

interface ActivityLogRecord {
  id: string;
  family_id: string;
  actor_member_id: string | null;
  action_type: string;
  summary: string;
  created_at: string;
}

interface WebhookPayload {
  type: "INSERT" | "UPDATE" | "DELETE";
  table: string;
  schema: string;
  record: ActivityLogRecord;
  old_record: ActivityLogRecord | null;
}

// Module-scope cache for the Google OAuth access token so we don't mint a new
// one on every invocation within the same isolate's lifetime.
let cachedAccessToken: { token: string; expiresAt: number } | null = null;

/**
 * Obtains a short-lived OAuth2 access token for the FCM HTTP v1 API using the
 * service account JSON supplied via FIREBASE_SERVICE_ACCOUNT_JSON. Uses
 * google-auth-library (imported via the `npm:` specifier, supported by
 * Supabase Edge Functions' Deno runtime) rather than hand-rolling JWT signing.
 */
async function getFcmAccessToken(): Promise<string> {
  const now = Date.now();
  if (cachedAccessToken && cachedAccessToken.expiresAt > now + 60_000) {
    return cachedAccessToken.token;
  }

  const serviceAccountJson = Deno.env.get("FIREBASE_SERVICE_ACCOUNT_JSON");
  if (!serviceAccountJson) {
    throw new Error("Missing FIREBASE_SERVICE_ACCOUNT_JSON secret");
  }

  const credentials = JSON.parse(serviceAccountJson);
  const auth = new GoogleAuth({
    credentials,
    scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
  });

  const client = await auth.getClient();
  const tokenResponse = await client.getAccessToken();
  const token = typeof tokenResponse === "string" ? tokenResponse : tokenResponse.token;
  if (!token) {
    throw new Error("Failed to obtain FCM access token from service account");
  }

  // Access tokens minted by Google are valid for ~1 hour; cache conservatively.
  cachedAccessToken = { token, expiresAt: now + 55 * 60_000 };
  return token;
}

/**
 * Sends a single FCM push notification via the HTTP v1 API.
 * Failures are caught and logged per-token so one bad/stale token doesn't
 * abort delivery to the rest of the family.
 */
async function sendFcmPush(
  projectId: string,
  accessToken: string,
  fcmToken: string,
  title: string,
  body: string,
): Promise<void> {
  const url = `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`;

  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${accessToken}`,
    },
    body: JSON.stringify({
      message: {
        token: fcmToken,
        notification: { title, body },
      },
    }),
  });

  if (!response.ok) {
    const errorText = await response.text();
    console.error(`FCM send failed for token ${fcmToken.slice(0, 12)}...: ${response.status} ${errorText}`);
  }
}

Deno.serve(async (req: Request) => {
  try {
    const payload = (await req.json()) as WebhookPayload;

    // Only react to inserts on activity_log; ignore anything else defensively
    // in case the webhook is ever pointed at additional tables/events.
    if (payload.type !== "INSERT" || payload.table !== "activity_log") {
      return new Response(JSON.stringify({ ok: true, skipped: true }), { status: 200 });
    }

    const { family_id, actor_member_id, action_type, summary } = payload.record;

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceRoleKey) {
      throw new Error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
    }

    // Service-role client bypasses RLS -- required since this function needs
    // to read across all family_members / device_tokens / notification_preferences
    // rows, not just those visible to a particular authenticated user.
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    // 1. Find every member of this family except the person who performed
    //    the action -- they shouldn't be notified of their own activity.
    let membersQuery = supabase
      .from("family_members")
      .select("user_id")
      .eq("family_id", family_id);

    if (actor_member_id) {
      membersQuery = membersQuery.neq("id", actor_member_id);
    }

    const { data: members, error: membersError } = await membersQuery;
    if (membersError) throw membersError;

    const candidateUserIds = (members ?? [])
      .map((m: { user_id: string }) => m.user_id)
      .filter(Boolean);

    if (candidateUserIds.length === 0) {
      return new Response(JSON.stringify({ ok: true, notified: 0 }), { status: 200 });
    }

    // 2. Filter out users who have explicitly opted out of this exact
    //    action_type. Opt-out model: notification_preferences only ever
    //    contains rows for types a user has turned off (default enabled),
    //    so no row means "notify".
    const { data: prefs, error: prefsError } = await supabase
      .from("notification_preferences")
      .select("user_id, enabled")
      .eq("activity_type", action_type)
      .in("user_id", candidateUserIds);
    if (prefsError) throw prefsError;

    const disabledUserIds = new Set(
      (prefs ?? [])
        .filter((p: { user_id: string; enabled: boolean }) => p.enabled === false)
        .map((p: { user_id: string }) => p.user_id),
    );

    const userIdsToNotify = candidateUserIds.filter((id: string) => !disabledUserIds.has(id));
    if (userIdsToNotify.length === 0) {
      return new Response(JSON.stringify({ ok: true, notified: 0 }), { status: 200 });
    }

    // 3. Fetch FCM tokens for the remaining users.
    const { data: tokenRows, error: tokensError } = await supabase
      .from("device_tokens")
      .select("fcm_token")
      .in("user_id", userIdsToNotify);
    if (tokensError) throw tokensError;

    const fcmTokens = (tokenRows ?? [])
      .map((t: { fcm_token: string }) => t.fcm_token)
      .filter(Boolean);

    if (fcmTokens.length === 0) {
      return new Response(JSON.stringify({ ok: true, notified: 0 }), { status: 200 });
    }

    // 4. Send the push to each token via FCM HTTP v1.
    const projectId = Deno.env.get("FIREBASE_PROJECT_ID");
    if (!projectId) {
      throw new Error("Missing FIREBASE_PROJECT_ID secret");
    }

    const accessToken = await getFcmAccessToken();

    await Promise.all(
      fcmTokens.map((token: string) =>
        sendFcmPush(projectId, accessToken, token, "Kinly", summary)
      ),
    );

    return new Response(JSON.stringify({ ok: true, notified: fcmTokens.length }), { status: 200 });
  } catch (error) {
    console.error("notify-on-activity failed:", error);
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : String(error) }),
      { status: 500 },
    );
  }
});
