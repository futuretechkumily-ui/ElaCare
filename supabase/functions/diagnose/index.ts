// AI photo diagnosis for cardamom and pepper.
// Deploy:  supabase functions deploy diagnose
// Secret:  supabase secrets set ANTHROPIC_API_KEY=...
//
// Request (from the app, signed-in user only):
//   { crop, part?, lang, images: [base64 jpeg, max 3],
//     candidates: [{ id, name, signs }] }   // the app's disease guide for this crop
// Response:
//   { is_plant, matches: [{ disease_id, confidence, reason }], advice }
import Anthropic from "npm:@anthropic-ai/sdk";
import { createClient } from "npm:@supabase/supabase-js@2";

const LANGS: Record<string, string> = {
  ml: "Malayalam",
  ta: "Tamil",
  hi: "Hindi",
  en: "English",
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
  },
  required: ["is_plant", "matches", "advice"],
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
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);

  const body = await req.json();
  const images: string[] = (body.images ?? []).slice(0, 3);
  const candidates: { id: string; name: string; signs: string }[] =
    (body.candidates ?? []).slice(0, 30);
  if (images.length === 0) return json({ error: "no photo" }, 400);
  const language = LANGS[body.lang] ?? "English";
  const crop = body.crop === "pepper" ? "black pepper" : "small cardamom";

  const system =
    `You help smallholder ${crop} growers in the Idukki high ranges of Kerala, India, ` +
    `spot crop problems from phone photos. Compare what you see with the candidate list ` +
    `and only return disease_id values from it. Be honest about uncertainty: blurry or ` +
    `distant photos should get low confidence, and a healthy-looking plant gets no matches. ` +
    `Do not name specific chemical products or doses; the app links each problem to ` +
    `agronomist-reviewed advice. Write "reason" and "advice" in ${language}, in simple words.`;

  const list = candidates.map((c) => `- ${c.id}: ${c.name}. Signs: ${c.signs}`).join("\n");

  const response = await anthropic.beta.messages.create({
    model: "claude-opus-5-5",
    max_tokens: 4000,
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    system,
    output_config: { effort: "low", format: { type: "json_schema", schema: SCHEMA } },
    messages: [
      {
        role: "user",
        content: [
          ...images.map((data) => ({
            type: "image" as const,
            source: { type: "base64" as const, media_type: "image/jpeg" as const, data },
          })),
          {
            type: "text" as const,
            text: `Plant part: ${body.part ?? "not given"}.\nCandidate problems:\n${list}`,
          },
        ],
      },
    ],
  });

  if (response.stop_reason === "refusal") {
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
    return json(result);
  } catch {
    return json({ error: "bad model output" }, 502);
  }
});
