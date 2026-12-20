// Builds the push text from a notifications row, the same way the app's
// AppNotification.text() does. templates.json is exported from the app's
// strings by test/push_test.dart.
import templates from "./templates.json" with { type: "json" };

type Lang = "ml" | "ta" | "hi" | "en" | "or" | "bn";
const LANGS: string[] = ["ml", "ta", "hi", "en", "or", "bn"];
const T = templates as unknown as Record<string, Record<Lang, string>>;
// Labour work type names: code -> language -> name.
const WORK = (templates as unknown as Record<string, unknown>)["work"] as
  | Record<string, Record<Lang, string>>
  | undefined;

export function formatInr(amount: number): string {
  const negative = amount < 0;
  const whole = String(Math.round(Math.abs(amount)));
  let grouped = whole;
  if (whole.length > 3) {
    const last3 = whole.slice(-3);
    let rest = whole.slice(0, -3);
    const parts: string[] = [];
    while (rest.length > 2) {
      parts.unshift(rest.slice(-2));
      rest = rest.slice(0, -2);
    }
    if (rest) parts.unshift(rest);
    grouped = `${parts.join(",")},${last3}`;
  }
  return `${negative ? "-" : ""}₹${grouped}`;
}

export function render(
  kind: string,
  data: Record<string, unknown>,
  lang: string,
): { title: string; body: string } | null {
  const l = (LANGS.includes(lang) ? lang : "ml") as Lang;
  const template = T[kind]?.[l];
  if (!template) return null;
  const texts = data["texts"] as Record<string, string> | undefined;
  const values: Record<string, string> = {};
  for (const [k, v] of Object.entries(data)) {
    values[k] = (k === "price" || k === "amount" || k === "limit") &&
        typeof v === "number"
      ? formatInr(v)
      : k === "day" && typeof v === "string" && /^\d{4}-\d{2}-\d{2}/.test(v)
      ? `${Number(v.slice(8, 10))}/${Number(v.slice(5, 7))}`
      : k === "work" && typeof v === "string" && WORK?.[v]
      ? WORK[v][l]
      : String(v ?? "");
  }
  values["message"] = texts ? (texts[l] ?? texts["en"] ?? "") : "";
  const body = template.replace(/\{(\w+)\}/g, (_, k) => values[k] ?? "");
  return { title: T["app"][l], body };
}
