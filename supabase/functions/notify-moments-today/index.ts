// notify-moments-today
//
// Supabase Edge Function, run once daily via pg_cron (see
// supabase/migrations/0014_moments_daily_notify_cron.sql), that finds every
// moment whose next occurrence is today and pushes an FCM notification to
// every member of that moment's family.
//
// Required secrets (same as notify-on-activity, see its README):
//   FIREBASE_PROJECT_ID
//   FIREBASE_SERVICE_ACCOUNT_JSON
//
// Auto-injected by the Supabase platform:
//   SUPABASE_URL
//   SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { GoogleAuth } from "npm:google-auth-library@9";

interface MomentRow {
  id: string;
  family_id: string;
  title: string;
  icon: string;
  target_date: string; // YYYY-MM-DD
  recurring: boolean;
  custom_message: string | null;
}

let cachedAccessToken: { token: string; expiresAt: number } | null = null;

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

  cachedAccessToken = { token, expiresAt: now + 55 * 60_000 };
  return token;
}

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

/// True if [targetDate] (month/day, or exact date for non-recurring moments)
/// falls on [today].
function isMomentToday(row: MomentRow, today: Date): boolean {
  const target = new Date(row.target_date + "T00:00:00Z");
  if (row.recurring) {
    return target.getUTCMonth() === today.getUTCMonth() && target.getUTCDate() === today.getUTCDate();
  }
  return (
    target.getUTCFullYear() === today.getUTCFullYear() &&
    target.getUTCMonth() === today.getUTCMonth() &&
    target.getUTCDate() === today.getUTCDate()
  );
}

Deno.serve(async (_req: Request) => {
  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceRoleKey) {
      throw new Error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY");
    }
    const supabase = createClient(supabaseUrl, serviceRoleKey);

    const { data: moments, error: momentsError } = await supabase
      .from("moments")
      .select("id, family_id, title, icon, target_date, recurring, custom_message");
    if (momentsError) throw momentsError;

    const today = new Date();
    const todaysMoments = (moments ?? []).filter((m: MomentRow) => isMomentToday(m, today));

    if (todaysMoments.length === 0) {
      return new Response(JSON.stringify({ ok: true, moments: 0, notified: 0 }), { status: 200 });
    }

    const projectId = Deno.env.get("FIREBASE_PROJECT_ID");
    if (!projectId) throw new Error("Missing FIREBASE_PROJECT_ID secret");
    const accessToken = await getFcmAccessToken();

    let notified = 0;
    for (const moment of todaysMoments) {
      const { data: members, error: membersError } = await supabase
        .from("family_members")
        .select("user_id")
        .eq("family_id", moment.family_id);
      if (membersError) throw membersError;

      const userIds = (members ?? []).map((m: { user_id: string }) => m.user_id).filter(Boolean);
      if (userIds.length === 0) continue;

      const { data: tokenRows, error: tokensError } = await supabase
        .from("device_tokens")
        .select("fcm_token")
        .in("user_id", userIds);
      if (tokensError) throw tokensError;

      const fcmTokens = (tokenRows ?? []).map((t: { fcm_token: string }) => t.fcm_token).filter(Boolean);
      if (fcmTokens.length === 0) continue;

      const body = moment.custom_message ?? `Today is ${moment.title}!`;
      await Promise.all(
        fcmTokens.map((token: string) =>
          sendFcmPush(projectId, accessToken, token, `${moment.icon} ${moment.title}`, body)
        ),
      );
      notified += fcmTokens.length;
    }

    return new Response(
      JSON.stringify({ ok: true, moments: todaysMoments.length, notified }),
      { status: 200 },
    );
  } catch (error) {
    console.error("notify-moments-today failed:", error);
    return new Response(
      JSON.stringify({ ok: false, error: error instanceof Error ? error.message : String(error) }),
      { status: 500 },
    );
  }
});
