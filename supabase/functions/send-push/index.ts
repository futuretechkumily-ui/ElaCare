// Sends a phone push for each new in-app notification.
//
// Setup (see README "Push notifications"):
//   supabase secrets set FCM_SERVICE_ACCOUNT="$(cat service-account.json)" PUSH_SECRET=<long random text>
//   supabase functions deploy send-push --no-verify-jwt
// Then add a Database Webhook: table notifications, event INSERT, type
// Supabase Edge Function send-push, HTTP header x-push-secret: <PUSH_SECRET>.
import { createClient } from "npm:@supabase/supabase-js@2";
import { render } from "./render.ts";

type ServiceAccount = { client_email: string; private_key: string; project_id: string };

let cached: { token: string; until: number } | null = null;

// Kinds that need the user's attention at once (Jinu, 2026-12-20).
const LOUD = new Set([
  "quote_new",
  "quote_accepted",
  "lot_new",
  "lot_new_pepper",
  "support_new",
  "support_reply",
  "price_alert",
  "weather_alert",
]);

function b64url(bytes: Uint8Array | string): string {
  const b = typeof bytes === "string" ? new TextEncoder().encode(bytes) : bytes;
  let s = "";
  for (const c of b) s += String.fromCharCode(c);
  return btoa(s).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function accessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.until > now + 60) return cached.token;
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: sa.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = sa.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claims}`)),
  );
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claims}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`google token ${res.status}: ${await res.text()}`);
  const j = await res.json();
  cached = { token: j.access_token, until: now + (j.expires_in ?? 3600) };
  return cached.token;
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  const secret = Deno.env.get("PUSH_SECRET");
  if (!secret || req.headers.get("x-push-secret") !== secret) {
    return json({ error: "forbidden" }, 403);
  }
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
  if (!raw) return json({ error: "FCM_SERVICE_ACCOUNT not set" }, 500);
  const sa = JSON.parse(raw) as ServiceAccount;

  const payload = await req.json();
  const row = payload?.record;
  if (payload?.type !== "INSERT" || payload?.table !== "notifications" || !row) {
    return json({ skipped: "not a new notification" });
  }

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const [{ data: profile }, { data: tokens }] = await Promise.all([
    db.from("profiles").select("language").eq("id", row.user_id).maybeSingle(),
    db.from("push_tokens").select("token").eq("user_id", row.user_id),
  ]);
  if (!tokens?.length) return json({ sent: 0 });

  const text = render(row.kind, row.data ?? {}, profile?.language ?? "ml");
  if (!text) return json({ skipped: `no text for ${row.kind}` });

  const access = await accessToken(sa);
  let sent = 0;
  const gone: string[] = [];
  for (const { token } of tokens) {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: "POST",
        headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
        body: JSON.stringify({
          message: {
            token,
            notification: text,
            data: { kind: String(row.kind), id: String(row.id) },
            android: {
              priority: "high",
              // Sound and vibration; deals and new lots also pop up on top.
              notification: {
                // Channels are made by the app (MainActivity.kt); "alerts"
                // pops up on top of the screen.
                channel_id: LOUD.has(String(row.kind)) ? "elacare_alerts" : "elacare_general",
                sound: "default",
                default_vibrate_timings: true,
                notification_priority: LOUD.has(String(row.kind))
                  ? "PRIORITY_MAX"
                  : "PRIORITY_DEFAULT",
              },
            },
          },
        }),
      },
    );
    if (res.ok) {
      sent++;
    } else if (res.status === 404 || res.status === 400) {
      // Phone uninstalled the app or the token is no longer valid.
      gone.push(token);
    }
  }
  if (gone.length) await db.from("push_tokens").delete().in("token", gone);
  return json({ sent, removed: gone.length });
});
