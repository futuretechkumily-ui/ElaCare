// AI compare of two photo sets of a cardamom history (migration 0051).
// Deploy:  supabase functions deploy compare-photos
// Secrets: ANTHROPIC_API_KEY (already set for diagnose)
//          COMPARE_MODEL (optional; default claude-opus-5-5,
//                         e.g. claude-haiku-5-5 for a cheaper answer)
//
// Request (signed-in planter, or their family helper with x-act-as):
//   { history_id, then_id, now_id, lang }
// Response:
//   { id, created_at, then_id, now_id, result: { is_plant, same_plant, summary,
//     changes: [{ part, trend, what }], watch: [..], next_step, confidence },
//     used, limit }
//   429 { error: "limit", used, limit } when this month's compares are used up.
import Anthropic from "npm:@anthropic-ai/sdk";
import { createClient } from "npm:@supabase/supabase-js@2";
import { encodeBase64 } from "jsr:@std/encoding@1/base64";
import { publicKey } from "../_shared/keys.ts";
import {
  cleanResult,
  daysBetween,
  describeBetween,
  type Entry,
  mediaType,
  photoPairs,
  SCHEMA,
  SLOT_TEXT,
  supportsFallback,
  systemPrompt,
} from "./compare.ts";

const anthropic = new Anthropic({ apiKey: Deno.env.get("ANTHROPIC_API_KEY") });

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-act-as",
};

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  // As the caller, so the database checks the plan and the owner (and a
  // family helper's x-act-as).
  const headers: Record<string, string> = {
    Authorization: req.headers.get("Authorization") ?? "",
  };
  const actAs = req.headers.get("x-act-as");
  if (actAs) headers["x-act-as"] = actAs;
  const asUser = createClient(Deno.env.get("SUPABASE_URL")!, publicKey(), {
    global: { headers },
  });
  const { data: { user } } = await asUser.auth.getUser();
  if (!user) return json({ error: "not signed in" }, 401);

  const body = await req.json().catch(() => ({}));
  const { history_id, then_id, now_id } = body as Record<string, string>;
  const lang = typeof body.lang === "string" ? body.lang : "en";
  if (!history_id || !then_id || !now_id) return json({ error: "bad request" }, 400);

  const { data: begin, error: beginErr } = await asUser.rpc("begin_compare", {
    p_history: history_id,
    p_then: then_id,
    p_now: now_id,
    p_lang: lang,
  });
  if (beginErr) return json({ error: "not allowed", detail: beginErr.message }, 403);
  if (!begin?.ok) return json({ error: "limit", used: begin?.used, limit: begin?.limit }, 429);
  const ticket = begin.ticket as string;

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const fail = async (error: string, status: number) => {
    await admin.from("history_ai_compares").update({ status: "failed" }).eq("id", ticket);
    return json({ error }, status);
  };

  try {
    // begin_compare checked that both sets are the caller's own.
    const { data: history } = await admin
      .from("crop_histories")
      .select("kind, planted_on")
      .eq("id", history_id)
      .single();
    const { data: rows } = await admin
      .from("crop_history_entries")
      .select("id, day, kind, stage, title, code, quantity, water_l, plants, hours, method, note, outcome, photos")
      .eq("history_id", history_id)
      .order("day");
    const entries = (rows ?? []) as (Entry & { id: string; photos: string[] })[];
    const a = entries.find((e) => e.id === then_id);
    const b = entries.find((e) => e.id === now_id);
    if (!a || !b) return await fail("photo sets not found", 404);
    // "Then" is the earlier day.
    const [then, now] = a.day <= b.day ? [a, b] : [b, a];

    const pairs = photoPairs(then.photos, now.photos);
    if (pairs.length === 0) return await fail("no photos", 400);
    const bucket = admin.storage.from("history-photos");
    const load = async (path: string) => {
      const { data, error } = await bucket.download(path);
      if (error || !data) throw new Error(`photo ${path}: ${error?.message}`);
      const bytes = new Uint8Array(await data.arrayBuffer());
      return { media_type: mediaType(bytes), data: encodeBase64(bytes) };
    };

    const content: Anthropic.Beta.BetaContentBlockParam[] = [];
    for (const [i, p] of pairs.entries()) {
      const view = p.slot ? SLOT_TEXT[p.slot] : "the plant or plot";
      for (const [label, path, day] of [
        ["Earlier", p.then, then.day],
        ["Later", p.now, now.day],
      ] as const) {
        const img = await load(path);
        content.push({ type: "text", text: `Pair ${i + 1}, ${view}. ${label} photo (${day}):` });
        content.push({ type: "image", source: { type: "base64", ...img } });
      }
    }

    const age = (day: string) =>
      history?.planted_on ? daysBetween(history.planted_on, day) : null;
    const between = describeBetween(entries, then.day, now.day);
    content.push({
      type: "text",
      text: [
        history?.kind === "planting"
          ? "This is a new planting followed from land preparation."
          : "These are plants that were already growing.",
        `Earlier photos: ${then.day}${age(then.day) != null ? ` (${age(then.day)} days after planting)` : ""}` +
          (then.stage ? `, stage ${then.stage}` : ""),
        `Later photos: ${now.day}${age(now.day) != null ? ` (${age(now.day)} days after planting)` : ""}` +
          (now.stage ? `, stage ${now.stage}` : ""),
        `Days between: ${daysBetween(then.day, now.day)}`,
        between.length
          ? `What the farmer recorded in between:\n${between.map((l) => `- ${l}`).join("\n")}`
          : "The farmer recorded nothing in between.",
        "Compare each pair and answer in the JSON format.",
      ].join("\n"),
    });

    const model = Deno.env.get("COMPARE_MODEL")?.trim() || "claude-opus-5-5";
    const response = await anthropic.beta.messages
      .create({
        model,
        max_tokens: 8000,
        ...(supportsFallback(model)
          ? { betas: ["server-side-fallback-2026-07-01"], fallbacks: "default" }
          : {}),
        system: systemPrompt(lang),
        output_config: { effort: "medium", format: { type: "json_schema", schema: SCHEMA } },
        messages: [{ role: "user", content }],
      } as Anthropic.Beta.MessageCreateParamsNonStreaming)
      .catch((e: unknown) => {
        console.error("model call failed", String(e));
        return null;
      });
    if (!response) return await fail("model unavailable", 503);
    if (response.stop_reason === "refusal") return await fail("declined", 422);

    const text = response.content
      .filter((c) => c.type === "text")
      .map((c) => (c as { text: string }).text)
      .join("");
    let result;
    try {
      result = cleanResult(JSON.parse(text));
    } catch {
      return await fail("bad model output", 502);
    }
    const { data: saved, error: saveErr } = await admin
      .from("history_ai_compares")
      .update({ status: "done", result, model: response.model ?? model })
      .eq("id", ticket)
      .select("id, created_at")
      .single();
    if (saveErr) return await fail("could not save", 500);
    return json({
      id: saved.id,
      created_at: saved.created_at,
      then_id: then.id,
      now_id: now.id,
      result,
      used: begin.used,
      limit: begin.limit,
    });
  } catch (e) {
    console.error("compare failed", String(e));
    return await fail("compare failed", 500);
  }
});
