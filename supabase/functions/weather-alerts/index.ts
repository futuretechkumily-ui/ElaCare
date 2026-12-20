// Daily weather warning (Batch 8). For every farm point (rounded to about
// 10 km) it reads tomorrow's forecast from Open-Meteo (free, no key) and,
// when heavy rain or strong wind is expected, notifies the farm owners.
// Each person gets at most one warning a day (weather_alert_log, 0043).
//
// Deploy:  supabase functions deploy weather-alerts --no-verify-jwt
// Secret:  the same IMPORT_SECRET as import-auction. Migration 0043 adds a
//          pg_cron job "weather-alerts" at 18:00 IST that reuses the
//          auction import's URL and secret header.
import { createClient } from "npm:@supabase/supabase-js@2";

// Warn at 50 mm of rain in the day or gusts of 50 km/h (spray washes off,
// fertiliser runs off, shade trees and panicles can break).
const RAIN_MM = 50;
const GUST_KMH = 50;

type Point = { lat: number; lon: number; users: string[]; place: string };

export function shouldWarn(rain: number | null, gust: number | null): boolean {
  return (rain ?? 0) >= RAIN_MM || (gust ?? 0) >= GUST_KMH;
}

async function tomorrow(lat: number, lon: number) {
  const url = new URL("https://api.open-meteo.com/v1/forecast");
  url.searchParams.set("latitude", String(lat));
  url.searchParams.set("longitude", String(lon));
  url.searchParams.set("daily", "precipitation_sum,wind_gusts_10m_max");
  url.searchParams.set("timezone", "Asia/Kolkata");
  url.searchParams.set("forecast_days", "2");
  const res = await fetch(url, { headers: { "User-Agent": "ElaCare weather alerts" } });
  if (!res.ok) throw new Error(`open-meteo HTTP ${res.status}`);
  const j = await res.json();
  const d = j.daily ?? {};
  return {
    day: (d.time ?? [])[1] as string | undefined,
    rain: (d.precipitation_sum ?? [])[1] as number | null,
    gust: (d.wind_gusts_10m_max ?? [])[1] as number | null,
  };
}

Deno.serve(async (req) => {
  const secret = Deno.env.get("IMPORT_SECRET");
  if (!secret || req.headers.get("x-import-secret") !== secret) {
    return new Response("forbidden", { status: 403 });
  }
  const db = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const { data, error } = await db.rpc("weather_points");
  if (error) return new Response(`db error: ${error.message}`, { status: 500 });

  let points = 0, warned = 0, failed = 0;
  for (const p of (data ?? []) as Point[]) {
    points++;
    try {
      const f = await tomorrow(Number(p.lat), Number(p.lon));
      if (!f.day || !shouldWarn(f.rain, f.gust)) continue;
      const { data: n, error: e } = await db.rpc("weather_notify", {
        p_users: p.users,
        p_day: f.day,
        p_rain: f.rain ?? 0,
        p_gust: f.gust ?? 0,
        p_place: p.place ?? "",
      });
      if (e) throw new Error(e.message);
      warned += Number(n ?? 0);
    } catch (_) {
      failed++;
    }
  }
  return new Response(JSON.stringify({ points, warned, failed }), {
    headers: { "Content-Type": "application/json" },
  });
});
