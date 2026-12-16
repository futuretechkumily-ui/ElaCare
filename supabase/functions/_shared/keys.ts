// The key that makes Supabase act as the signed-in caller (RLS applies).
// Older projects expose SUPABASE_ANON_KEY; newer ones may only expose
// SUPABASE_PUBLISHABLE_KEYS, a JSON map like {"default": "sb_publishable_..."}.
export function publicKey(): string {
  const anon = Deno.env.get("SUPABASE_ANON_KEY");
  if (anon) return anon;
  const raw = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS");
  if (raw) {
    try {
      const keys = JSON.parse(raw) as Record<string, string>;
      const key = keys["default"] ?? Object.values(keys)[0];
      if (key) return key;
    } catch {
      // fall through
    }
  }
  throw new Error("No SUPABASE_ANON_KEY or SUPABASE_PUBLISHABLE_KEYS");
}
