// Reads the Spices Board cardamom e-auction archive (and the Kochi pepper
// price) into tool/site/prices.json for the website. Same parser as the app.
//   node --experimental-strip-types tool/site/fetch_prices.mjs
// The first run reads about a year of auctions; later runs only the newest.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { parseCardamom, parsePepper } from '../../supabase/functions/import-auction/parse.ts';

const FILE = new URL('./prices.json', import.meta.url);
const CARDAMOM = 'https://indianspices.com/marketing/price/domestic/daily-price-small.html';
const PEPPER = 'https://indianspices.com/marketing/price/domestic/current-market-price';
const FULL_PAGES = 62; // 10 auctions a page, two a day: about a year

async function get(url) {
  for (let i = 1; ; i++) {
    try {
      const r = await fetch(url, {
        headers: { 'User-Agent': 'ElaCare price import' },
        signal: AbortSignal.timeout(30000),
      });
      if (!r.ok) throw new Error(`HTTP ${r.status}`);
      return await r.text();
    } catch (e) {
      if (i === 3) throw new Error(`${url}: ${e.message}`);
      await new Promise((ok) => setTimeout(ok, 3000 * i));
    }
  }
}

/** Table rows without their serial number, so a row seen on two pages is one row. */
export function uniqueRows(pages) {
  const seen = new Map();
  for (const html of pages) {
    for (const tr of html.match(/<tr[\s\S]*?<\/tr>/gi) ?? []) {
      const key = tr.replace(/<td[^>]*>[\s\S]*?<\/td>/i, '').replace(/<[^>]*>|\s/g, '');
      if (!seen.has(key)) seen.set(key, tr);
    }
  }
  return [...seen.values()].join('');
}

/** Newest first. A day read only in part never replaces a fuller one. */
export function merge(old, fresh) {
  const by = new Map(old.map((d) => [d.day, d]));
  for (const d of fresh) {
    const had = by.get(d.day);
    if (!had || (d.sessions?.length ?? 0) >= (had.sessions?.length ?? 0)) by.set(d.day, d);
  }
  return [...by.values()].sort((a, b) => (a.day < b.day ? 1 : -1));
}

const sane = (d) =>
  d.avg_price > 0 && (d.max_price == null || d.max_price >= d.avg_price) &&
  (d.sessions ?? []).every((s) => s.max_price >= s.avg_price && (s.min_price ?? 0) <= s.avg_price);

async function main() {
  const store = existsSync(FILE)
    ? JSON.parse(readFileSync(FILE, 'utf8'))
    : { cardamom: [], pepper: [] };
  const count = store.cardamom.length < 100 ? FULL_PAGES : 2;
  const pages = [];
  for (let p = 1; p <= count; p++) {
    pages.push(await get(p === 1 ? CARDAMOM : `${CARDAMOM}?page=${p}`));
    if (p < count) await new Promise((ok) => setTimeout(ok, 500));
  }
  let fresh = parseCardamom(uniqueRows(pages));
  if (!fresh.length) throw new Error('No auctions found: the Spices Board page may have changed.');
  // The oldest day may continue on the next page.
  const oldest = fresh.reduce((m, d) => (d.day < m ? d.day : m), fresh[0].day);
  fresh = fresh.filter((d) => d.day !== oldest);
  for (const d of fresh.filter((d) => !sane(d))) console.warn('Skipped, prices do not add up:', d.day);
  store.cardamom = merge(store.cardamom, fresh.filter(sane));
  try {
    store.pepper = merge(store.pepper, parsePepper(await get(PEPPER)).filter(sane));
  } catch (e) {
    console.warn('Pepper price not read:', e.message); // cardamom still goes out
  }
  writeFileSync(FILE, JSON.stringify(store, null, 1) + '\n');
  console.log(`${store.cardamom.length} cardamom days, newest ${store.cardamom[0].day}; ${store.pepper.length} pepper days`);
}

if (process.argv[1] && import.meta.url.endsWith(process.argv[1].split('/').pop())) await main();
