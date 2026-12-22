// Deletes the signed-in user's account (Google Play account-deletion rule).
// Deploy:  supabase functions deploy delete-account
// Uses the project's built-in SUPABASE_SERVICE_ROLE_KEY; no extra secret.
//
// 1. Checks the caller is signed in and is not the only admin.
// 2. Removes their files from storage (lot-photos, case-photos and
//    support-files under <uid>/).
// 3. Deletes the auth user; migration 0016 makes the database delete the
//    profile and all personal rows (store bookings keep the amount only).
import { createClient } from "npm:@supabase/supabase-js@2";
import { publicKey } from "../_shared/keys.ts";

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

const BUCKETS = ["lot-photos", "case-photos", "support-files"];

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  const asUser = createClient(
    Deno.env.get("SUPABASE_URL")!,
    publicKey(),
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
  const { data: { user } } = await asUser.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);

  const { data: allowed, error: checkError } = await asUser.rpc("can_delete_me");
  if (checkError) return json({ error: checkError.message }, 500);
  if (allowed === false) return json({ error: "last_admin" }, 409);

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  for (const bucket of BUCKETS) {
    // Files are stored as <uid>/<time>_<n>.jpg; remove them page by page.
    for (let page = 0; page < 50; page++) {
      const { data: files, error } = await admin.storage.from(bucket).list(user.id, {
        limit: 100,
      });
      if (error || !files || files.length === 0) break;
      const { error: removeError } = await admin.storage
        .from(bucket)
        .remove(files.map((f) => `${user.id}/${f.name}`));
      if (removeError) return json({ error: removeError.message }, 500);
      if (files.length < 100) break;
    }
  }

  const { error } = await admin.auth.admin.deleteUser(user.id);
  if (error) return json({ error: error.message }, 500);
  return json({ deleted: true });
});
