// Pure checks on Google's SubscriptionPurchaseV2 answer, kept apart so
// they can be tested without Deno or network.
export type PlayCheck =
  | { ok: true; state: string; expires: string | null; acknowledge: boolean }
  | { ok: false; reason: string };

// States in which the user has paid for the current period. CANCELED
// still has access until expiryTime; EXPIRED and ON_HOLD give a past or
// missing date, which simply does not extend the plan.
const KNOWN = new Set([
  "SUBSCRIPTION_STATE_ACTIVE",
  "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
  "SUBSCRIPTION_STATE_CANCELED",
  "SUBSCRIPTION_STATE_EXPIRED",
  "SUBSCRIPTION_STATE_ON_HOLD",
  "SUBSCRIPTION_STATE_PAUSED",
]);

// deno-lint-ignore no-explicit-any
export function checkPurchase(v2: any, expectedProduct: string, userId: string): PlayCheck {
  if (!v2 || typeof v2 !== "object") return { ok: false, reason: "no data" };
  const state = String(v2.subscriptionState ?? "");
  if (state === "SUBSCRIPTION_STATE_PENDING") return { ok: false, reason: "pending" };
  if (!KNOWN.has(state)) return { ok: false, reason: `state ${state}` };
  const items: Array<{ productId?: string; expiryTime?: string }> = v2.lineItems ?? [];
  const item = items.find((i) => i.productId === expectedProduct);
  if (!item) return { ok: false, reason: "wrong product" };
  const owner = v2.externalAccountIdentifiers?.obfuscatedExternalAccountId;
  if (owner && owner !== userId) return { ok: false, reason: "other account" };
  return {
    ok: true,
    state,
    expires: item.expiryTime ?? null,
    acknowledge: v2.acknowledgementState === "ACKNOWLEDGEMENT_STATE_PENDING",
  };
}
