// Pure parsers for the Spices Board price pages (no Deno or network code here,
// so they can be tested on their own).

export type DayPrice = {
  day: string; // YYYY-MM-DD
  crop: "cardamom" | "pepper";
  avg_price: number;
  max_price: number | null;
  lots_sold: number | null;
  quantity_kg: number | null;
  source: string;
  sessions?: Session[] | null;
};

/** One auction (one auctioneer) on a day. */
export type Session = {
  auctioneer: string;
  lots: number;
  arrived_kg: number | null;
  sold_kg: number;
  max_price: number;
  min_price: number | null;
  avg_price: number;
};

const MONTHS: Record<string, string> = {
  jan: "01", feb: "02", mar: "03", apr: "04", may: "05", jun: "06",
  jul: "07", aug: "08", sep: "09", oct: "10", nov: "11", dec: "12",
};

/** "14-Dec-2026" -> "2026-12-14" */
export function isoDay(s: string): string | null {
  const m = /^(\d{1,2})-([A-Za-z]{3})-(\d{4})$/.exec(s.trim());
  if (!m) return null;
  const mon = MONTHS[m[2].toLowerCase()];
  return mon ? `${m[3]}-${mon}-${m[1].padStart(2, "0")}` : null;
}

function decode(s: string): string {
  return s
    .replace(/<[^>]*>/g, " ")
    .replace(/&nbsp;/g, " ")
    .replace(/&amp;/g, "&")
    .replace(/\s+/g, " ")
    .trim();
}

/** Every table row as a list of cell texts. */
export function rows(html: string): string[][] {
  const out: string[][] = [];
  for (const tr of html.match(/<tr[\s\S]*?<\/tr>/gi) ?? []) {
    const cells = [...tr.matchAll(/<t[dh][^>]*>([\s\S]*?)<\/t[dh]>/gi)].map((m) =>
      decode(m[1])
    );
    if (cells.length) out.push(cells);
  }
  return out;
}

const num = (s: string) => {
  const v = Number(s.replace(/,/g, ""));
  return Number.isFinite(v) ? v : NaN;
};

/**
 * Small cardamom e-auction table:
 * Sno | Date of Auction | Auctioneer | No.of Lots | Total Qty Arrived (Kgs) |
 * Qty Sold (Kgs) | MaxPrice (Rs./Kg) | MinPrice (Rs./Kg) | Avg.Price (Rs./Kg)
 * Several auctions can run on one day: combine them, weighting the average
 * by quantity sold.
 */
export function parseCardamom(html: string): DayPrice[] {
  const byDay = new Map<
    string,
    { lots: number; sold: number; value: number; max: number; sessions: Session[] }
  >();
  for (const c of rows(html)) {
    if (c.length < 9) continue;
    const day = isoDay(c[1]);
    const lots = num(c[3]), sold = num(c[5]), max = num(c[6]), avg = num(c[8]);
    if (!day || [lots, sold, max, avg].some(Number.isNaN) || sold <= 0) continue;
    const d = byDay.get(day) ?? { lots: 0, sold: 0, value: 0, max: 0, sessions: [] };
    d.lots += lots;
    d.sold += sold;
    d.value += avg * sold;
    d.max = Math.max(d.max, max);
    const arrived = num(c[4]), min = num(c[7]);
    d.sessions.push({
      auctioneer: c[2],
      lots,
      arrived_kg: Number.isNaN(arrived) ? null : arrived,
      sold_kg: sold,
      max_price: max,
      min_price: Number.isNaN(min) ? null : min,
      avg_price: avg,
    });
    byDay.set(day, d);
  }
  return [...byDay.entries()].map(([day, d]) => ({
    day,
    crop: "cardamom",
    avg_price: Math.round((d.value / d.sold) * 100) / 100,
    max_price: d.max,
    lots_sold: d.lots,
    quantity_kg: Math.round(d.sold * 10) / 10,
    source: "Spices Board e-auction",
    sessions: d.sessions,
  }));
}

/**
 * "Current Market Price of Key Spices" table:
 * Date | Spice | Market Centre | State | Grade | Source | Min | Max | Avg
 * Uses black pepper, Cochin, ungarbled (the usual farm-gate reference).
 */
export function parsePepper(html: string): DayPrice[] {
  const out: DayPrice[] = [];
  let prev: string[] | null = null;
  for (let c of rows(html)) {
    if (c.length >= 9) {
      prev = c;
    } else if (prev && c.length >= 4 && isoDay(c[0]) === null) {
      // Merged cells (rowspan on Date, Spice, Market Centre...) leave the
      // leading columns out of the following rows: take them from above.
      c = [...prev.slice(0, 9 - c.length), ...c];
    } else {
      continue;
    }
    const day = isoDay(c[0]);
    if (
      !day || !/pepper/i.test(c[1]) || !/cochin|kochi/i.test(c[2]) ||
      !/^\s*un-?garbled/i.test(c[4])
    ) {
      continue;
    }
    const avg = num(c[8]);
    if (Number.isNaN(avg)) continue;
    const max = num(c[7]);
    out.push({
      day,
      crop: "pepper",
      avg_price: avg,
      max_price: Number.isNaN(max) ? null : max,
      lots_sold: null,
      quantity_kg: null,
      source: `Spices Board market price, Kochi ungarbled (${c[5] || "IPSTA"})`,
      sessions: null,
    });
  }
  return out;
}
