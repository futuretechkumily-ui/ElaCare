// Daily import of cardamom auction and pepper market prices from the
// Spices Board website into `auction_prices`.
//
// Deploy:  supabase functions deploy import-auction --no-verify-jwt
// Secret:  supabase secrets set IMPORT_SECRET=<long random string>
// Run it daily with pg_cron (see README "Automatic auction prices").
import { createClient } from "npm:@supabase/supabase-js@2";
import { parseCardamom, parsePepper } from "./parse.ts";

const CARDAMOM_URL = "https://indianspices.com/marketing/price/domestic/daily-price-small.html";
const PEPPER_URL = "https://indianspices.com/marketing/price/domestic/current-market-price";

async function page(url: string): Promise<string> {
  const res = await fetch(url, { headers: { "User-Agent": "ElaCare price import" } });
  if (!res.ok) throw new Error(`${url}: HTTP ${res.status}`);
  return await res.text();
}

Deno.serve(async (req) => {
  // Only the scheduler (or an admin) may run the import.
  const secret = Deno.env.get("IMPORT_SECRET");
  if (!secret || req.headers.get("x-import-secret") !== secret) {
    return new Response("forbidden", { status: 403 });
  }

  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const report: Record<string, unknown> = {};
  for (const [name, url, parse] of [
    ["cardamom", CARDAMOM_URL, parseCardamom],
    ["pepper", PEPPER_URL, parsePepper],
  ] as const) {
    try {
      const html = await page(url);
      const rows = parse(html);
      if (rows.length === 0) {
        // Say what came back, so the admin can tell a changed table from a
        // blocked or empty page.
        const title = /<title[^>]*>([\s\S]*?)<\/title>/i.exec(html)?.[1]?.trim() ?? "";
        const tables = (html.match(/<table/gi) ?? []).length;
        report[name] =
          `no rows found (page layout may have changed; ${html.length} bytes, ` +
          `${tables} table(s), title "${title.slice(0, 60)}")`;
        continue;
      }
      const { error } = await db.from("auction_prices").upsert(rows, { onConflict: "day,crop" });
      report[name] = error ? `db error: ${error.message}` : `${rows.length} day(s) saved`;
    } catch (e) {
      report[name] = `fetch failed: ${(e as Error).message}`;
    }
  }
  return new Response(JSON.stringify(report), {
    headers: { "Content-Type": "application/json" },
  });
});
