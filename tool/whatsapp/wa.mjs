// WhatsApp helper for the ElaCare login code (run on your PC, Node 18+).
//
// Reads WHATSAPP_TOKEN, WHATSAPP_WABA_ID, WHATSAPP_PHONE_ID from
// D:\ElaCare-Media\.env (or the file given with --env). Never prints the token.
//
//   node wa.mjs create            create the "elacare_otp" authentication template
//   node wa.mjs status            show the template's review status
//   node wa.mjs check             show token scopes, account review and display-name status
//   node wa.mjs test 9961144235   send a test code 123456 to that number
import { readFileSync } from "node:fs";

const VERSION = "v23.0";
const NAME = "elacare_otp";
const LANG = "en";

function loadEnv() {
  const i = process.argv.indexOf("--env");
  const file = i > 0 ? process.argv[i + 1] : "D:\\ElaCare-Media\\.env";
  let text = "";
  try {
    text = readFileSync(file, "utf8");
  } catch {
    console.error(`Cannot read ${file}`);
    process.exit(1);
  }
  const env = {};
  for (const line of text.split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/);
    if (m) env[m[1]] = m[2].replace(/^["']|["']$/g, "");
  }
  return env;
}

async function call(method, path, token, body, soft = false) {
  const res = await fetch(`https://graph.facebook.com/${VERSION}/${path}`, {
    method,
    headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok) {
    const e = json.error || {};
    console.error(`Error ${res.status}: ${e.message || "unknown"} (code ${e.code ?? "-"}, subcode ${e.error_subcode ?? "-"})`);
    if (e.error_user_msg) console.error(e.error_user_msg);
    if (soft) return null;
    process.exit(1);
  }
  return json;
}

const env = loadEnv();
const need = (k) => {
  if (!env[k]) {
    console.error(`${k} is missing in .env`);
    process.exit(1);
  }
  return env[k];
};
const token = need("WHATSAPP_TOKEN");
const cmd = process.argv[2];

if (cmd === "create") {
  const r = await call("POST", `${need("WHATSAPP_WABA_ID")}/message_templates`, token, {
    name: NAME,
    language: LANG,
    category: "AUTHENTICATION",
    components: [
      { type: "BODY", add_security_recommendation: true },
      { type: "FOOTER", code_expiration_minutes: 10 },
      { type: "BUTTONS", buttons: [{ type: "OTP", otp_type: "COPY_CODE", text: "Copy code" }] },
    ],
  });
  console.log(`Template sent for review: id ${r.id}, status ${r.status}`);
} else if (cmd === "status") {
  const r = await call("GET", `${need("WHATSAPP_WABA_ID")}/message_templates?name=${NAME}&fields=name,status,language,category`, token);
  if (!r.data?.length) console.log("No template named elacare_otp yet.");
  for (const t of r.data ?? []) console.log(`${t.name} (${t.language}, ${t.category}): ${t.status}`);
} else if (cmd === "check") {
  // Shows why template creation may be blocked. Never prints the token.
  const dbg = await call("GET", `debug_token?input_token=${encodeURIComponent(token)}`, token, null, true);
  if (dbg?.data) {
    const d = dbg.data;
    console.log(`Token: valid=${d.is_valid}, type=${d.type}, expires=${d.expires_at ? new Date(d.expires_at * 1000).toISOString() : "never"}`);
    console.log(`Scopes: ${(d.scopes ?? []).join(", ")}`);
    for (const g of d.granular_scopes ?? []) console.log(`  ${g.scope}: ${(g.target_ids ?? ["all"]).join(", ")}`);
  }
  const waba = need("WHATSAPP_WABA_ID");
  const w = await call("GET", `${waba}?fields=name,account_review_status,business_verification_status,ownership_type,currency`, token, null, true);
  if (w) console.log(`WABA ${waba}: ${JSON.stringify(w)}`);
  if (env.WHATSAPP_PHONE_ID) {
    const ph = await call("GET", `${env.WHATSAPP_PHONE_ID}?fields=display_phone_number,verified_name,name_status,new_name_status,code_verification_status,quality_rating,status,platform_type`, token, null, true);
    if (ph) console.log(`Phone: ${JSON.stringify(ph)}`);
  }
  const ph2 = await call("GET", `${waba}/phone_numbers?fields=id,display_phone_number,verified_name,name_status`, token, null, true);
  if (ph2) console.log(`Numbers on this WABA: ${JSON.stringify(ph2.data)}`);
} else if (cmd === "test") {
  const digits = (process.argv[3] || "").replace(/\D/g, "");
  if (digits.length < 10) {
    console.error("Give a phone number: node wa.mjs test 9961144235");
    process.exit(1);
  }
  const to = digits.length === 10 ? `91${digits}` : digits;
  const r = await call("POST", `${need("WHATSAPP_PHONE_ID")}/messages`, token, {
    messaging_product: "whatsapp",
    to,
    type: "template",
    template: {
      name: NAME,
      language: { code: LANG },
      components: [
        { type: "body", parameters: [{ type: "text", text: "123456" }] },
        { type: "button", sub_type: "url", index: "0", parameters: [{ type: "text", text: "123456" }] },
      ],
    },
  });
  console.log(`Sent to ${to}: ${r.messages?.[0]?.id ? "OK" : JSON.stringify(r)}`);
} else {
  console.log("Use: node wa.mjs create | status | check | test <phone>");
}
