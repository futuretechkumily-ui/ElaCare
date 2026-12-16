// node --experimental-strip-types supabase/functions/sms-hook/msg91_test.ts
import assert from "node:assert/strict";
import { msg91Mobile, msg91Ok, msg91Request } from "./msg91.ts";

assert.equal(msg91Mobile("+919961144235"), "919961144235");
assert.equal(msg91Mobile("919961144235"), "919961144235");
assert.equal(msg91Mobile("9961144235"), "919961144235");

const r = msg91Request({ authKey: "k", templateId: "t1", otpVar: "otp" }, "+919961144235", "123456");
assert.equal(r.url, "https://control.msg91.com/api/v5/flow");
assert.equal((r.init.headers as Record<string, string>).authkey, "k");
assert.deepEqual(JSON.parse(r.init.body), {
  template_id: "t1", short_url: "0",
  recipients: [{ mobiles: "919961144235", otp: "123456" }],
});
const r2 = msg91Request({ authKey: "k", templateId: "t1", otpVar: "OTP" }, "9961144235", "9");
assert.equal(JSON.parse(r2.init.body).recipients[0].OTP, "9");

assert.equal(msg91Ok(200, { type: "success", message: "x" }), true);
assert.equal(msg91Ok(200, { type: "error", message: "bad" }), false);
assert.equal(msg91Ok(401, null), false);
console.log("sms-hook: all checks pass");
