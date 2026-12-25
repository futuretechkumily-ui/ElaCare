// node --experimental-strip-types supabase/functions/test-accounts/accounts_test.ts
import assert from "node:assert/strict";
import { missingRoles, TEST_ROLES } from "./accounts.ts";

assert.equal(TEST_ROLES.length, 8);
assert.equal(new Set(TEST_ROLES.map((r) => r.phone)).size, 8);
for (const r of TEST_ROLES) assert.match(r.phone, /^915\d{9}$/);
assert.deepEqual(missingRoles(["planter", "buyer"]).map((r) => r.role), [
  "store_owner", "b2b", "dryer", "worker", "advisor", "officer",
]);
assert.equal(missingRoles(TEST_ROLES.map((r) => r.role)).length, 0);
console.log("test-accounts: all passed");
