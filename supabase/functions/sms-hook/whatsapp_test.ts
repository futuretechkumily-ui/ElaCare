// node --experimental-strip-types supabase/functions/sms-hook/whatsapp_test.ts
import assert from "node:assert/strict";
import { otpChannels, waMobile, whatsappOk, whatsappRequest } from "./whatsapp.ts";

assert.equal(waMobile("+919961144235"), "919961144235");
assert.equal(waMobile("9961144235"), "919961144235");

const r = whatsappRequest(
  { token: "T", phoneNumberId: "123", template: "elacare_otp", lang: "en", version: "v23.0" },
  "+919961144235",
  "654321",
);
assert.equal(r.url, "https://graph.facebook.com/v23.0/123/messages");
assert.equal((r.init.headers as Record<string, string>).Authorization, "Bearer T");
const b = JSON.parse(r.init.body);
assert.equal(b.to, "919961144235");
assert.equal(b.template.name, "elacare_otp");
assert.equal(b.template.components[0].parameters[0].text, "654321");
assert.equal(b.template.components[1].sub_type, "url");
assert.equal(b.template.components[1].parameters[0].text, "654321");

assert.equal(whatsappOk(200, { messages: [{ id: "wamid.x" }] }), true);
assert.equal(whatsappOk(200, { error: { message: "x" } }), false);
assert.equal(whatsappOk(400, { messages: [{ id: "x" }] }), false);

assert.deepEqual(otpChannels(undefined), ["sms"]);
assert.deepEqual(otpChannels("whatsapp"), ["whatsapp"]);
assert.deepEqual(otpChannels("WhatsApp, sms"), ["whatsapp", "sms"]);
assert.deepEqual(otpChannels("fax"), ["sms"]);
console.log("whatsapp: all checks pass");
