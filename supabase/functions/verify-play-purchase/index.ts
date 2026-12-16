// Checks a Google Play subscription purchase and starts the user's plan.
//
// Setup (README "Google Play Billing"):
//   supabase secrets set PLAY_SERVICE_ACCOUNT="$(cat play-service-account.json)"
//   supabase functions deploy verify-play-purchase
// The service account needs "View financial data" and "Manage orders and
// subscriptions" for this app in Play Console → Users and permissions.
//
// Body: { productId, token }  after a purchase, or
//       { refresh: true }     to re-check the user's latest token (renewals).
import { createClient } from "npm:@supabase/supabase-js@2";
import { googleAccessToken, type ServiceAccount } from "../_shared/google_auth.ts";
import { checkPurchase } from "./check.ts";
import { publicKey } from "../_shared/keys.ts";

const PACKAGE = Deno.env.get("PLAY_PACKAGE") ?? "app.elacare.mobile";
const API = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PACKAGE}/purchases`;
const SCOPE = "https://www.googleapis.com/auth/androidpublisher";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  const raw = Deno.env.get("PLAY_SERVICE_ACCOUNT");
  if (!raw) return json({ error: "PLAY_SERVICE_ACCOUNT not set" }, 500);
  const sa = JSON.parse(raw) as ServiceAccount;

  const asUser = createClient(
    Deno.env.get("SUPABASE_URL")!,
    publicKey(),
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
  const { data: { user } } = await asUser.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data: profile } = await admin
    .from("profiles").select("role, blocked").eq("id", user.id).single();
  if (!profile || profile.blocked) return json({ error: "no profile" }, 403);
  const { data: expected } = await admin.rpc("plan_play_product", { p_role: profile.role });
  if (!expected) return json({ error: "no plan for role" }, 400);

  const body = await req.json().catch(() => ({}));
  let token: string | undefined = body?.token;
  if (body?.refresh) {
    const { data: last } = await admin
      .from("play_purchases").select("token")
      .eq("user_id", user.id).order("updated_at", { ascending: false })
      .limit(1).maybeSingle();
    if (!last) return json({ ok: true, none: true });
    token = last.token;
  } else if (body?.productId !== expected) {
    return json({ error: "wrong product" }, 400);
  }
  if (!token || typeof token !== "string" || token.length > 4096) {
    return json({ error: "no token" }, 400);
  }

  const access = await googleAccessToken(sa, SCOPE);
  const res = await fetch(`${API}/subscriptionsv2/tokens/${encodeURIComponent(token)}`, {
    headers: { Authorization: `Bearer ${access}` },
  });
  if (!res.ok) return json({ error: `google ${res.status}`, detail: await res.text() }, 502);
  const check = checkPurchase(await res.json(), expected, user.id);
  if (!check.ok) return json({ error: check.reason }, 409);

  const { data: until, error } = await admin.rpc("apply_play_purchase", {
    p_user: user.id,
    p_token: token,
    p_product: expected,
    p_state: check.state,
    p_expires: check.expires,
  });
  if (error) return json({ error: error.message }, 409);

  // The app also confirms it; this covers a phone that went offline first.
  if (check.acknowledge) {
    await fetch(
      `${API}/subscriptions/${expected}/tokens/${encodeURIComponent(token)}:acknowledge`,
      { method: "POST", headers: { Authorization: `Bearer ${access}` } },
    ).catch(() => {});
  }
  return json({ ok: true, paid_until: until, state: check.state });
});
