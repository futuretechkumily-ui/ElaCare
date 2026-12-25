// node --experimental-strip-types supabase/functions/compare-photos/compare_test.ts
import assert from "node:assert/strict";
import { cleanResult, describeBetween, mediaType, photoPairs, slotOf, supportsFallback } from "./compare.ts";

assert.equal(slotOf("u1/abc-def_wholeClump.jpg"), "wholeClump");
assert.equal(slotOf("u1/abc_p2.jpg"), "p2");
assert.equal(slotOf("u1/odd.jpg"), "p1");

// Same views on both days, app order, at most 3.
assert.deepEqual(
  photoPairs(
    ["u/a_panicle.jpg", "u/a_wholeClump.jpg", "u/a_stemBase.jpg"],
    ["u/b_wholeClump.jpg", "u/b_panicle.jpg"],
  ),
  [
    { slot: "wholeClump", then: "u/a_wholeClump.jpg", now: "u/b_wholeClump.jpg" },
    { slot: "panicle", then: "u/a_panicle.jpg", now: "u/b_panicle.jpg" },
  ],
);
// No common view: first photo of each.
assert.deepEqual(photoPairs(["u/a_p1.jpg"], ["u/b_wholeClump.jpg"]), [
  { slot: null, then: "u/a_p1.jpg", now: "u/b_wholeClump.jpg" },
]);
assert.deepEqual(photoPairs([], ["u/b_p1.jpg"]), []);

const lines = describeBetween(
  [
    { day: "2026-10-01", kind: "photo" },
    { day: "2026-10-20", kind: "fertilizer", title: "Urea", quantity: "50 g", method: "soil", plants: 10 },
    { day: "2026-09-01", kind: "spray", title: "too early" },
    { day: "2026-10-05", kind: "disease", code: "cd_capsule_rot", outcome: "worse", note: "  many\n spots " },
  ],
  "2026-10-01",
  "2026-11-01",
);
assert.deepEqual(lines, [
  "2026-10-05 | Problem seen | (capsule rot) | outcome: worse | many spots",
  "2026-10-20 | Fertiliser | Urea | 50 g | in the soil | 10 plants",
]);

const r = cleanResult({
  is_plant: true,
  summary: " ok ",
  changes: [{ part: "x", trend: "up", what: "new leaves" }, { part: "panicle", trend: "better", what: "" }],
  watch: ["a", "", "b", "c", "d"],
  next_step: "wait",
  confidence: "sure",
});
assert.equal(r.summary, "ok");
assert.deepEqual(r.changes, [{ part: "other", trend: "unclear", what: "new leaves" }]);
assert.deepEqual(r.watch, ["a", "b", "c"]);
assert.equal(r.confidence, "low");
assert.equal(r.same_plant, true);
assert.equal(cleanResult(null).summary, "");

assert.equal(mediaType(new Uint8Array([0xff, 0xd8, 0xff])), "image/jpeg");
assert.equal(mediaType(new Uint8Array([0x89, 0x50, 0x4e, 0x47])), "image/png");
assert.equal(supportsFallback("claude-opus-5-5"), true);
assert.equal(supportsFallback("claude-haiku-5-5"), false);
console.log("compare-photos: all passed");
