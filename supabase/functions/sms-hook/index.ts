// Supabase Auth "Send SMS" hook: sends the login OTP through MSG91
// (an Indian SMS company that handles TRAI DLT templates).
//
// Secrets (Edge Functions → Secrets):
//   SEND_SMS_HOOK_SECRET  from Authentication → Hooks (the part after "v1,whsec_")
//   MSG91_AUTH_KEY        MSG91 → API → Auth key
//   MSG91_TEMPLATE_ID     MSG91 SMS template id (DLT-approved OTP template)
//   MSG91_OTP_VAR         optional; the template's variable name (default "otp")
// Deploy: supabase functions deploy sms-hook --no-verify-jwt
import { Webhook } from "npm:standardwebhooks@1.0.0";
import { msg91Ok, msg91Request } from "./msg91.ts";

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function fail(message: string, status = 500) {
  return json({ error: { http_code: status, message } }, status);
}

Deno.serve(async (req) => {
  const raw = await req.text();
  const secret = (Deno.env.get("SEND_SMS_HOOK_SECRET") ?? "").replace("v1,whsec_", "");
  if (!secret) return fail("SEND_SMS_HOOK_SECRET not set");

  let payload: { user?: { phone?: string }; sms?: { otp?: string } };
  try {
    payload = new Webhook(secret).verify(raw, Object.fromEntries(req.headers)) as typeof payload;
  } catch {
    return fail("bad signature", 401);
  }

  const phone = payload.user?.phone;
  const otp = payload.sms?.otp;
  if (!phone || !otp) return fail("phone or otp missing", 400);

  const authKey = Deno.env.get("MSG91_AUTH_KEY");
  const templateId = Deno.env.get("MSG91_TEMPLATE_ID");
  if (!authKey || !templateId) return fail("MSG91 secrets not set");

  const { url, init } = msg91Request(
    { authKey, templateId, otpVar: Deno.env.get("MSG91_OTP_VAR") || "otp" },
    phone,
    otp,
  );
  try {
    const res = await fetch(url, init);
    const body = await res.json().catch(() => null);
    if (!msg91Ok(res.status, body)) {
      // Never log the OTP or the auth key.
      console.error("msg91 failed", res.status, (body as { message?: string })?.message);
      return fail("SMS could not be sent", 502);
    }
    return json({});
  } catch (e) {
    console.error("msg91 error", String(e));
    return fail("SMS could not be sent", 502);
  }
});
