// node --experimental-strip-types supabase/functions/delete-account/storage_test.ts
import assert from "node:assert/strict";
import { type Bucket, phone10, removeFolder } from "./storage.ts";

/** In-memory bucket that lists like Supabase: files plus virtual folders. */
function fakeBucket(paths: string[]): Bucket & { left: Set<string> } {
  const left = new Set(paths);
  return {
    left,
    list(path, { limit, offset }) {
      const items = new Map<string, string | null>();
      for (const p of left) {
        if (!p.startsWith(`${path}/`)) continue;
        const rest = p.slice(path.length + 1);
        const slash = rest.indexOf("/");
        if (slash === -1) items.set(rest, "file-id");
        else items.set(rest.slice(0, slash), null);
      }
      const data = [...items].map(([name, id]) => ({ name, id }))
        .slice(offset, offset + limit);
      return Promise.resolve({ data, error: null });
    },
    remove(ps) {
      for (const p of ps) left.delete(p);
      return Promise.resolve({ error: null });
    },
  };
}

// Nested dryer photos (<uid>/<dryer>/<file>) and plain files are all removed;
// other users' files stay.
const files = [
  "u1/a.jpg",
  "u1/d1/1.jpg",
  "u1/d1/2.jpg",
  "u1/d2/x/3.jpg",
  "u2/keep.jpg",
  "u10/keep.jpg",
];
const b = fakeBucket(files);
assert.equal(await removeFolder(b, "u1"), 4);
assert.deepEqual([...b.left].sort(), ["u10/keep.jpg", "u2/keep.jpg"]);

// More than one page of files.
const many = fakeBucket(Array.from({ length: 250 }, (_, i) => `s1/${i}.jpg`));
assert.equal(await removeFolder(many, "s1"), 250);
assert.equal(many.left.size, 0);

// Empty or missing folder.
assert.equal(await removeFolder(fakeBucket([]), "nobody"), 0);
assert.equal(await removeFolder(fakeBucket(["x/y.jpg"]), ""), 0);

// A storage error stops the deletion.
const broken: Bucket = {
  list: () => Promise.resolve({ data: [{ name: "f.jpg", id: "1" }], error: null }),
  remove: () => Promise.resolve({ error: { message: "denied" } }),
};
await assert.rejects(removeFolder(broken, "u1"), /denied/);

assert.equal(phone10("919961144235"), "9961144235");
assert.equal(phone10("+91 99611 44235"), "9961144235");
assert.equal(phone10(""), null);
assert.equal(phone10(undefined), null);

console.log("delete-account storage tests passed");
