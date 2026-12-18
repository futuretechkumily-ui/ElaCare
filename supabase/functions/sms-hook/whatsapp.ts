// Builds the WhatsApp Cloud API (Meta) request for one login code, sent with
// an approved "Authentication" template that has a copy-code button.
// Kept apart from index.ts so it can be tested without Deno.

export interface WhatsAppConfig {
  token: string;        // permanent System User access token
  phoneNumberId: string; // WhatsApp Manager → Phone numbers → Phone number ID
  template: string;     // approved authentication template name
  lang: string;         // template language code, e.g. "en" or "en_US"
  version: string;      // Graph API version, e.g. "v23.0"
}

/** WhatsApp wants the country code first and no "+": 919961144235. */
export function waMobile(phone: string): string {
  const digits = phone.replace(/\D/g, "");
  return digits.length === 10 ? `91${digits}` : digits;
}

export function whatsappRequest(cfg: WhatsAppConfig, phone: string, otp: string) {
  return {
    url: `https://graph.facebook.com/${cfg.version}/${cfg.phoneNumberId}/messages`,
    init: {
      method: "POST",
      headers: {
        Authorization: `Bearer ${cfg.token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        messaging_product: "whatsapp",
        recipient_type: "individual",
        to: waMobile(phone),
        type: "template",
        template: {
          name: cfg.template,
          language: { code: cfg.lang },
          components: [
            { type: "body", parameters: [{ type: "text", text: otp }] },
            {
              type: "button",
              sub_type: "url",
              index: "0",
              parameters: [{ type: "text", text: otp }],
            },
          ],
        },
      }),
    },
  };
}

/** Meta answers with {"messages":[{"id":...}]} when the message is accepted. */
export function whatsappOk(status: number, body: unknown): boolean {
  const msgs = (body as { messages?: unknown[] } | null)?.messages;
  return status >= 200 && status < 300 && Array.isArray(msgs) && msgs.length > 0;
}

/** Order of channels from OTP_CHANNELS, e.g. "whatsapp,sms" (default "sms"). */
export function otpChannels(value: string | undefined): ("whatsapp" | "sms")[] {
  const out: ("whatsapp" | "sms")[] = [];
  for (const c of (value || "sms").toLowerCase().split(/[,\s]+/)) {
    if ((c === "whatsapp" || c === "sms") && !out.includes(c)) out.push(c);
  }
  return out.length ? out : ["sms"];
}
