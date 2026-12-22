// AI photo diagnosis for cardamom and pepper.
// Deploy:  supabase functions deploy diagnose
// Secret:  supabase secrets set ANTHROPIC_API_KEY=...
//
// Request (from the app, signed-in user only):
//   { crop, part?, lang,
//     photos: [{ view?, data: base64 jpeg }],  // max 3 first photos + 3 extra views
//     follow_up: bool,                          // true when the extra views are included
//     candidates: [{ id, name, signs, look_at }] }  // the app's disease guide for this crop
//   (older apps send images: [base64 jpeg] instead of photos)
// Response:
//   { is_plant, matches: [{ disease_id, confidence, reason }], advice,
//     photo_requests: [{ view, why }] }   // extra photos needed to be sure; empty on follow_up
import Anthropic from "npm:@anthropic-ai/sdk";
import { createClient } from "npm:@supabase/supabase-js@2";
import { publicKey } from "../_shared/keys.ts";

const LANGS: Record<string, string> = {
  ml: "Malayalam",
  ta: "Tamil",
  hi: "Hindi",
  en: "English",
};

// Extra photos the app knows how to ask for (labels and how-to are in the app).
const VIEWS: Record<string, string> = {
  leafTop: "a whole leaf, upper side, close up",
  leafUnder: "the underside of a leaf, close up",
  youngLeaf: "the youngest, still-rolled or newly opened leaf",
  wholeClump: "the whole clump / plant from 2-3 steps away",
  stemBase: "the base of the tiller (pseudostem) or vine where it meets the soil",
  stemCut: "a tiller or shoot split open lengthwise",
  panicle: "a panicle (flower stalk) or pepper spike",
  capsule: "capsules or berries close up",
  capsuleCut: "a capsule or berry cut open",
  root: "dug-up roots with soil washed off",
  rhizome: "the rhizome at the base, soil cleared",
};

const SCHEMA = {
  type: "object",
  properties: {
    is_plant: {
      type: "boolean",
      description: "false if the photos do not show a cardamom or pepper plant part",
    },
    matches: {
      type: "array",
      description: "Up to 3 likely problems from the candidate list, best first. Empty if healthy or unclear.",
      items: {
        type: "object",
        properties: {
          disease_id: { type: "string" },
          confidence: { type: "string", enum: ["high", "medium", "low"] },
          reason: { type: "string", description: "One short sentence: what in the photo points to this." },
        },
        required: ["disease_id", "confidence", "reason"],
        additionalProperties: false,
      },
    },
    advice: {
      type: "string",
      description: "Two or three short sentences of practical next steps for the farmer.",
    },
    photo_requests: {
      type: "array",
      description:
        "Up to 3 extra photos that would tell the likely problems apart. Empty when the top match is high confidence, the plant looks healthy, or this is a follow-up.",
      items: {
        type: "object",
        properties: {
          view: { type: "string", enum: Object.keys(VIEWS) },
          why: {
            type: "string",
            description: "One short sentence for the farmer: what this photo will show and which problems it separates.",
          },
        },
        required: ["view", "why"],
        additionalProperties: false,
      },
    },
  },
  required: ["is_plant", "matches", "advice", "photo_requests"],
  additionalProperties: false,
};

const anthropic = new Anthropic(); // reads ANTHROPIC_API_KEY

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // Only signed-in users may call the model.
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    publicKey(),
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);

  const body = await req.json();
  type Photo = { view?: string; data: string };
  const sent: Photo[] = Array.isArray(body.photos)
    ? body.photos
    : (body.images ?? []).map((data: string) => ({ data }));
  const firstPhotos = sent.filter((p) => !p.view || !(p.view in VIEWS)).slice(0, 3);
  const extraPhotos = sent.filter((p) => p.view && p.view in VIEWS).slice(0, 3);
  const images = [...firstPhotos, ...extraPhotos];
  const followUp = body.follow_up === true || extraPhotos.length > 0;
  const candidates: { id: string; name: string; signs: string; look_at?: string }[] =
    (body.candidates ?? []).slice(0, 30);
  if (images.length === 0) return json({ error: "no photo" }, 400);

  // Daily limit (migration 0027): free 1, trial/paid 4. The scan is
  // reserved before the model is called (migration 0047), so requests sent
  // at the same moment cannot all pass the limit; it is given back below if
  // the model gives no answer.
  const { data: scan, error: scanErr } = await supabase.rpc("begin_scan", { p_follow_up: followUp });
  if (scanErr) return json({ error: "limit check failed" }, 500);
  if (!scan?.ok) return json({ error: "limit", ...(scan?.status ?? {}) }, 429);
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const giveBack = async () => {
    await admin.rpc("cancel_scan", {
      p_user: user.id,
      p_ticket: scan.ticket,
      p_follow_up: scan.follow_up === true,
    });
  };
  const language = LANGS[body.lang] ?? "English";
  const crop = body.crop === "pepper" ? "black pepper" : "small cardamom";

  const system =
    `You help smallholder ${crop} growers in the Idukki high ranges of Kerala, India, ` +
    `spot crop problems from phone photos. Compare what you see with the candidate list ` +
    `and only return disease_id values from it. Be honest about uncertainty: blurry or ` +
    `distant photos should get low confidence, and a healthy-looking plant gets no matches. ` +
    `Do not name specific chemical products or doses; the app links each problem to ` +
    `agronomist-reviewed advice. Write "reason", "advice" and "why" in ${language}, in simple words.\n\n` +
    `If one photo is not enough to be sure (no high-confidence match, or two or more ` +
    `candidates look alike in what you can see), ask for extra photos in photo_requests: ` +
    `pick the 1-3 views that best separate the likely candidates (each candidate's ` +
    `"look at" hint says where its signs show), skip views the farmer already sent, and ` +
    `in "why" say what to look for. Still return your best current guesses in matches. ` +
    `Do not ask for photos when you are already sure, when the plant looks healthy, or ` +
    `when the photos are not of a plant.\n` +
    (followUp
      ? `This is a follow-up: the farmer already sent the extra views you asked for ` +
        `(each labelled). Give your final answer now and leave photo_requests empty. ` +
        `If it is still unclear, say so in advice and suggest asking an advisor.`
      : `Views you can ask for:\n` +
        Object.entries(VIEWS).map(([k, v]) => `- ${k}: ${v}`).join("\n"));

  const list = candidates
    .map((c) => `- ${c.id}: ${c.name}. Signs: ${c.signs}` + (c.look_at ? ` Look at: ${c.look_at}.` : ""))
    .join("\n");

  const response = await anthropic.beta.messages
    .create({
      model: "claude-opus-5-5",
      max_tokens: 8000,
      betas: ["server-side-fallback-2026-07-01"],
      fallbacks: "default",
      system,
      output_config: { effort: "medium", format: { type: "json_schema", schema: SCHEMA } },
      messages: [
        {
          role: "user",
          content: [
            ...images.flatMap((p, i) => [
              {
                type: "text" as const,
                text: p.view ? `Extra photo ${i + 1}: ${VIEWS[p.view]}` : `Photo ${i + 1}`,
              },
              {
                type: "image" as const,
                source: { type: "base64" as const, media_type: "image/jpeg" as const, data: p.data },
              },
            ]),
            {
              type: "text" as const,
              text: `Plant part: ${body.part ?? "not given"}.\nCandidate problems:\n${list}`,
            },
          ],
        },
      ],
    })
    .catch((e: unknown) => {
      console.error("model call failed", String(e));
      return null;
    });
  if (!response) {
    await giveBack();
    return json({ error: "model unavailable" }, 503);
  }

  if (response.stop_reason === "refusal") {
    await giveBack();
    return json({ error: "declined" }, 422);
  }
  const text = response.content
    .filter((b) => b.type === "text")
    .map((b) => (b as { text: string }).text)
    .join("");
  try {
    const result = JSON.parse(text);
    const ids = new Set(candidates.map((c) => c.id));
    result.matches = (result.matches ?? []).filter((m: { disease_id: string }) => ids.has(m.disease_id));
    const asked = new Set(extraPhotos.map((p) => p.view));
    result.photo_requests = followUp || result.is_plant === false
      ? []
      : (result.photo_requests ?? [])
        .filter((r: { view: string }) => r.view in VIEWS && !asked.has(r.view))
        .slice(0, 3);
    // The scan was counted when it was reserved; this is the count after it.
    result.scans = scan.status ?? null;
    return json(result);
  } catch {
    await giveBack();
    return json({ error: "bad model output" }, 502);
  }
});
