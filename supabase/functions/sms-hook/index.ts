// Supabase Auth "Send SMS" hook: sends the login OTP on WhatsApp (Meta
// Cloud API) and/or by SMS through MSG91 (handles TRAI DLT templates).
//
// Secrets (Edge Functions → Secrets):
//   SEND_SMS_HOOK_SECRET  from Authentication → Hooks (the part after "v1,whsec_")
//   OTP_CHANNELS          "whatsapp", "sms" or "whatsapp,sms" (tried in order;
//                         default "sms")
//   WHATSAPP_TOKEN        Meta System User permanent access token
//   WHATSAPP_PHONE_ID     WhatsApp phone number ID
//   WHATSAPP_TEMPLATE     approved authentication template (default "elacare_otp")
//   WHATSAPP_LANG         template language code (default "en")
//   WHATSAPP_API_VERSION  Graph API version (default "v23.0")
//   MSG91_AUTH_KEY        MSG91 → API → Auth key
//   MSG91_TEMPLATE_ID     MSG91 SMS template id (DLT-approved OTP template)
//   MSG91_OTP_VAR         optional; the template's variable name (default "otp")
// Deploy: supabase functions deploy sms-hook --no-verify-jwt
import { Webhook } from "npm:standardwebhooks@1.0.0";
import { msg91Ok, msg91Request } from "./msg91.ts";
import { otpChannels, whatsappOk, whatsappRequest } from "./whatsapp.ts";

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

function fail(message: string, status = 500) {
  return json({ error: { http_code: status, message } }, status);
}

async function sendWhatsApp(phone: string, otp: string): Promise<boolean> {
  const token = Deno.env.get("WHATSAPP_TOKEN");
  const phoneNumberId = Deno.env.get("WHATSAPP_PHONE_ID");
  if (!token || !phoneNumberId) {
    console.error("WhatsApp secrets not set");
    return false;
  }
  const { url, init } = whatsappRequest(
    {
      token,
      phoneNumberId,
      template: Deno.env.get("WHATSAPP_TEMPLATE") || "elacare_otp",
      lang: Deno.env.get("WHATSAPP_LANG") || "en",
      version: Deno.env.get("WHATSAPP_API_VERSION") || "v23.0",
    },
    phone,
    otp,
  );
  try {
    const res = await fetch(url, init);
    const body = await res.json().catch(() => null);
    if (whatsappOk(res.status, body)) return true;
    // Never log the OTP or the token.
    console.error(
      "whatsapp failed",
      res.status,
      (body as { error?: { message?: string } } | null)?.error?.message,
    );
  } catch (e) {
    console.error("whatsapp error", String(e));
  }
  return false;
}

async function sendSms(phone: string, otp: string): Promise<boolean> {
  const authKey = Deno.env.get("MSG91_AUTH_KEY");
  const templateId = Deno.env.get("MSG91_TEMPLATE_ID");
  if (!authKey || !templateId) {
    console.error("MSG91 secrets not set");
    return false;
  }
  const { url, init } = msg91Request(
    { authKey, templateId, otpVar: Deno.env.get("MSG91_OTP_VAR") || "otp" },
    phone,
    otp,
  );
  try {
    const res = await fetch(url, init);
    const body = await res.json().catch(() => null);
    if (msg91Ok(res.status, body)) return true;
    // Never log the OTP or the auth key.
    console.error("msg91 failed", res.status, (body as { message?: string } | null)?.message);
  } catch (e) {
    console.error("msg91 error", String(e));
  }
  return false;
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

  for (const channel of otpChannels(Deno.env.get("OTP_CHANNELS"))) {
    const sent = channel === "whatsapp"
      ? await sendWhatsApp(phone, otp)
      : await sendSms(phone, otp);
    if (sent) return json({});
  }
  return fail("OTP could not be sent", 502);
});
