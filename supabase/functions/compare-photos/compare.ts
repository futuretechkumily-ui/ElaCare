// Pure parts of compare-photos (no Deno or network), tested by
// compare_test.ts with: node --experimental-strip-types supabase/functions/compare-photos/compare_test.ts

export const LANGS: Record<string, string> = {
  ml: "Malayalam",
  ta: "Tamil",
  hi: "Hindi",
  en: "English",
  or: "Odia",
  bn: "Bengali",
};

// Slots of the app's photo sets (lib/history/crop_history.dart PhotoSlot).
export const SLOT_TEXT: Record<string, string> = {
  wholeClump: "the whole clump from 2-3 steps away",
  stemBase: "the base of the stems / collar at the soil",
  panicle: "the panicles (flower and capsule shoots) at the base",
  p1: "photo 1",
  p2: "photo 2",
  p3: "photo 3",
};
const SLOT_ORDER = ["wholeClump", "stemBase", "panicle", "p1", "p2", "p3"];

/** Slot name of a stored photo path `<owner>/<entry>_<slot>.jpg`. */
export function slotOf(path: string): string {
  const name = path.split("/").pop()!.split(".")[0];
  const slot = name.split("_").pop()!;
  return slot in SLOT_TEXT ? slot : "p1";
}

/**
 * Photo pairs to send: the same view on both days, at most three, in the
 * app's order. When no view is in both sets, the first photo of each.
 */
export function photoPairs(
  thenPhotos: string[],
  nowPhotos: string[],
): { slot: string | null; then: string; now: string }[] {
  const a = new Map(thenPhotos.map((p) => [slotOf(p), p]));
  const b = new Map(nowPhotos.map((p) => [slotOf(p), p]));
  const both = SLOT_ORDER.filter((s) => a.has(s) && b.has(s)).slice(0, 3);
  if (both.length === 0) {
    if (thenPhotos.length === 0 || nowPhotos.length === 0) return [];
    return [{ slot: null, then: thenPhotos[0], now: nowPhotos[0] }];
  }
  return both.map((s) => ({ slot: s, then: a.get(s)!, now: b.get(s)! }));
}

export type Entry = {
  id?: string;
  day: string;
  kind: string;
  stage?: string | null;
  title?: string | null;
  code?: string | null;
  quantity?: string | null;
  water_l?: number | null;
  plants?: number | null;
  hours?: number | null;
  method?: string | null;
  note?: string | null;
  outcome?: string | null;
};

const KIND_TEXT: Record<string, string> = {
  spray: "Spray / drench",
  fertilizer: "Fertiliser",
  disease: "Problem seen",
  result: "Result noted by the farmer",
  note: "Note",
  advice: "Advisor's advice",
  water: "Irrigation",
};

function clip(s: string | null | undefined, n: number): string {
  const t = (s ?? "").replace(/\s+/g, " ").trim();
  return t.length > n ? `${t.slice(0, n)}…` : t;
}

/** Days from ISO day [a] to [b]. */
export function daysBetween(a: string, b: string): number {
  return Math.round((Date.parse(b) - Date.parse(a)) / 86400000);
}

/**
 * What was done between the two photo days, one line each, oldest first,
 * at most 40 lines. Problem codes are the app's guide ids (cd_...), which
 * the model can read as names.
 */
export function describeBetween(entries: Entry[], from: string, to: string): string[] {
  return entries
    .filter((e) => e.kind !== "photo" && e.day >= from && e.day <= to)
    .sort((x, y) => (x.day < y.day ? -1 : x.day > y.day ? 1 : 0))
    .slice(-40)
    .map((e) => {
      const parts = [
        e.day,
        KIND_TEXT[e.kind] ?? e.kind,
        clip(e.title, 120),
        e.code ? `(${e.code.replace(/^cd_/, "").replace(/_/g, " ")})` : "",
        clip(e.quantity, 160),
        e.method ? (e.method === "leaf" ? "on the leaves" : "in the soil") : "",
        e.water_l ? `${e.water_l} L water` : "",
        e.plants ? `${e.plants} plants` : "",
        e.hours ? `${e.hours} h` : "",
        e.outcome ? `outcome: ${e.outcome}` : "",
        clip(e.note, 200),
      ];
      return parts.filter((p) => p !== "").join(" | ");
    });
}

export const TRENDS = ["better", "same", "worse", "unclear"] as const;
export const PARTS = ["wholeClump", "stemBase", "panicle", "leaves", "soil", "other"] as const;

export const SCHEMA = {
  type: "object",
  additionalProperties: false,
  required: ["is_plant", "same_plant", "summary", "changes", "watch", "next_step", "confidence"],
  properties: {
    is_plant: { type: "boolean" },
    same_plant: { type: "boolean" },
    summary: { type: "string" },
    changes: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["part", "trend", "what"],
        properties: {
          part: { type: "string", enum: [...PARTS] },
          trend: { type: "string", enum: [...TRENDS] },
          what: { type: "string" },
        },
      },
    },
    watch: { type: "array", items: { type: "string" } },
    next_step: { type: "string" },
    confidence: { type: "string", enum: ["low", "medium", "high"] },
  },
};

export function systemPrompt(lang: string): string {
  const language = LANGS[lang] ?? "English";
  return (
    `You help smallholder small-cardamom growers in the Idukki high ranges of Kerala, India. ` +
    `A farmer photographs the same plant or plot every few weeks. You get an earlier and a later ` +
    `photo of the same view, side by side, and what the farmer did in between. Say what changed: ` +
    `new tillers and leaves, leaf colour and drying, spots or rot, stem base / collar, panicles ` +
    `and capsules, weeds and mulch.\n` +
    `Be honest and careful:\n` +
    `- Phone photos differ in light, distance and angle; do not call those differences a change.\n` +
    `- If the two photos do not look like the same plant or plot, set same_plant false and say so.\n` +
    `- If a photo is not of a plant, set is_plant false.\n` +
    `- Use trend "unclear" when you cannot tell, and low confidence for blurry or distant photos.\n` +
    `- You may say whether what the farmer did seems to have helped, but never claim it for sure.\n` +
    `- Do not name chemical products or doses; for treatment, suggest asking the advisor or ` +
    `checking the app's problem guide.\n` +
    `Write summary, what, watch (at most 3 short points) and next_step in ${language}, in simple ` +
    `words a farmer understands. Keep summary to 2-3 sentences.`
  );
}

export type CompareResult = {
  is_plant: boolean;
  same_plant: boolean;
  summary: string;
  changes: { part: string; trend: string; what: string }[];
  watch: string[];
  next_step: string;
  confidence: string;
};

/** Keeps only known values, so the app can rely on the shape. */
export function cleanResult(raw: unknown): CompareResult {
  const r = (raw ?? {}) as Record<string, unknown>;
  const str = (v: unknown) => (typeof v === "string" ? v.trim() : "");
  const changes = Array.isArray(r.changes) ? r.changes : [];
  return {
    is_plant: r.is_plant !== false,
    same_plant: r.same_plant !== false,
    summary: str(r.summary),
    changes: changes
      .map((c) => c as Record<string, unknown>)
      .filter((c) => str(c.what) !== "")
      .slice(0, 8)
      .map((c) => ({
        part: (PARTS as readonly string[]).includes(c.part as string) ? (c.part as string) : "other",
        trend: (TRENDS as readonly string[]).includes(c.trend as string)
          ? (c.trend as string)
          : "unclear",
        what: str(c.what),
      })),
    watch: (Array.isArray(r.watch) ? r.watch : []).map(str).filter((s) => s !== "").slice(0, 3),
    next_step: str(r.next_step),
    confidence: ["low", "medium", "high"].includes(r.confidence as string)
      ? (r.confidence as string)
      : "low",
  };
}

/** Image type from the first bytes; the app uploads JPEG. */
export function mediaType(b: Uint8Array): "image/jpeg" | "image/png" | "image/webp" {
  if (b[0] === 0x89 && b[1] === 0x50) return "image/png";
  if (b[0] === 0x52 && b[1] === 0x49 && b[8] === 0x57 && b[9] === 0x45) return "image/webp";
  return "image/jpeg";
}

// Models that accept server-side fallbacks after a refusal.
const FALLBACK_MODELS = new Set([
  "claude-opus-5-5",
  "claude-opus-5",
  "claude-sonnet-5-5",
  "claude-fable-5-1",
  "claude-fable-5-2",
]);

export function supportsFallback(model: string): boolean {
  return FALLBACK_MODELS.has(model);
}
