// Deletes the signed-in user's account (Google Play account-deletion rule).
// Deploy:  supabase functions deploy delete-account
// Uses the project's built-in SUPABASE_SERVICE_ROLE_KEY; no extra secret.
//
// 1. Checks the caller is signed in and is not the only admin.
// 2. Removes their files from storage: everything under <uid>/ in
//    lot-photos, case-photos, support-files, dryer-photos and post-files, and
//    the attendance selfies of their staff records in staff-selfies (as a
//    store owner, and as a staff member).
// 3. Deletes the auth user; migration 0016 makes the database delete the
//    profile and all personal rows (store bookings keep the amount only).
import { createClient } from "npm:@supabase/supabase-js@2";
import { publicKey } from "../_shared/keys.ts";
import {
  type Bucket,
  phone10,
  removeFolder,
  SELFIE_BUCKET,
  USER_FOLDER_BUCKETS,
} from "./storage.ts";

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

  const bucket = (id: string) => admin.storage.from(id) as unknown as Bucket;
  try {
    for (const id of USER_FOLDER_BUCKETS) {
      await removeFolder(bucket(id), user.id);
    }
    // Selfies are filed by store_staff id: the staff of this owner (those rows
    // go with the account) and the user's own records as a staff member.
    const phone = phone10(user.phone);
    const { data: staff, error: staffError } = await admin
      .from("store_staff")
      .select("id")
      .or(phone ? `owner_id.eq.${user.id},phone.eq.${phone}` : `owner_id.eq.${user.id}`);
    if (staffError) throw new Error(staffError.message);
    for (const s of staff ?? []) {
      await removeFolder(bucket(SELFIE_BUCKET), s.id as string);
    }
  } catch (e) {
    return json({ error: `files: ${e instanceof Error ? e.message : String(e)}` }, 500);
  }

  const { error } = await admin.auth.admin.deleteUser(user.id);
  if (error) return json({ error: error.message }, 500);
  return json({ deleted: true });
});
