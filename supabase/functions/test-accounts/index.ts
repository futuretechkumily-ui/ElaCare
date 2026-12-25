// Makes the test accounts of admin test mode (migration 0052), one per role.
// Deploy:  supabase functions deploy test-accounts
//
// Request (admin only): {}            Response: { made: [role, ...] }
// The admin then opens them from Admin → Test mode (no sign-in needed).
import { createClient } from "npm:@supabase/supabase-js@2";
import { publicKey } from "../_shared/keys.ts";
import { missingRoles } from "./accounts.ts";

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

  // Only the admin's own session (no x-act-as).
  const asUser = createClient(Deno.env.get("SUPABASE_URL")!, publicKey(), {
    global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } },
  });
  const { data: { user } } = await asUser.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);
  const { data: isAdmin } = await asUser.rpc("is_admin");
  if (isAdmin !== true) return json({ error: "admin only" }, 403);

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data: have, error } = await admin
    .from("profiles")
    .select("role")
    .eq("is_test", true);
  if (error) return json({ error: error.message }, 500);

  const made: string[] = [];
  for (const t of missingRoles((have ?? []).map((r) => r.role as string))) {
    // The sign-in account first (or the one left from an earlier try).
    let id: string | undefined;
    const created = await admin.auth.admin.createUser({
      phone: t.phone,
      phone_confirm: true,
      user_metadata: { test_account: true },
    });
    if (created.data.user) {
      id = created.data.user.id;
    } else {
      const { data: old } = await admin
        .from("profiles")
        .select("id")
        .eq("phone", t.phone)
        .maybeSingle();
      id = old?.id;
      if (!id) {
        // Made before, but without a profile: find it by phone.
        for (let page = 1; page <= 20 && !id; page++) {
          const { data: list } = await admin.auth.admin.listUsers({ page, perPage: 200 });
          if (!list?.users?.length) break;
          id = list.users.find((u) => u.phone === t.phone)?.id;
        }
      }
      if (!id) return json({ error: `could not make ${t.role}: ${created.error?.message}` }, 500);
    }
    const { error: pErr } = await admin.from("profiles").upsert({
      id,
      full_name: t.name,
      phone: t.phone,
      role: t.role,
      language: "ml",
      is_test: true,
    });
    if (pErr) return json({ error: `profile ${t.role}: ${pErr.message}` }, 500);
    made.push(t.role);
  }
  return json({ made });
});
