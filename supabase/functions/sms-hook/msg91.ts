// Builds the MSG91 request for one OTP SMS. Kept apart from index.ts so it
// can be tested without Deno.

export interface Msg91Config {
  authKey: string;
  templateId: string; // DLT-approved MSG91 template (Flow) id
  otpVar: string;     // variable name used in the template, e.g. "otp"
}

/** MSG91 wants the country code first and no "+": 919961144235. */
export function msg91Mobile(phone: string): string {
  const digits = phone.replace(/\D/g, "");
  return digits.length === 10 ? `91${digits}` : digits;
}

export function msg91Request(cfg: Msg91Config, phone: string, otp: string) {
  return {
    url: "https://control.msg91.com/api/v5/flow",
    init: {
      method: "POST",
      headers: {
        authkey: cfg.authKey,
        "Content-Type": "application/json",
        accept: "application/json",
      },
      body: JSON.stringify({
        template_id: cfg.templateId,
        short_url: "0",
        recipients: [{ mobiles: msg91Mobile(phone), [cfg.otpVar]: otp }],
      }),
    },
  };
}

/** MSG91 answers HTTP 200 with {"type":"error"} on some failures. */
export function msg91Ok(status: number, body: unknown): boolean {
  const type = (body as { type?: string } | null)?.type;
  return status >= 200 && status < 300 && type !== "error";
}
