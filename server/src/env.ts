/** Bindings and settings (wrangler.jsonc `vars`; secrets via `wrangler secret put`). */
export interface Env {
  DB: D1Database;
  /** Feedback screenshots (R2). */
  FEEDBACK: R2Bucket;
  /** Sign in with Apple audience: the app's bundle ID. */
  APPLE_CLIENT_ID: string;
  /** The paid Apple Developer team ID (not secret). */
  APPLE_TEAM_ID: string;
  /** Secret: the Sign in with Apple key's ID. */
  APPLE_KEY_ID?: string;
  /** Secret: the Sign in with Apple key (.p8, PKCS#8 PEM). */
  APPLE_PRIVATE_KEY?: string;
  /** Secret: base64 of 32 bytes; encrypts Apple refresh tokens at rest. */
  TOKEN_ENC_KEY?: string;
  /** Ticket 04: Google sign-in's audience — the iOS OAuth client ID (not secret; wrangler.jsonc `vars`). Unset: the
   *  Google route answers 503 server_not_configured. */
  GOOGLE_CLIENT_ID?: string;
  /** Secret: the developer's OpenAI key (ticket 06). Never sent to the app; without it the AI routes answer 503. */
  OPENAI_API_KEY?: string;
  /** Secret (nutrition N8): the user's api.data.gov key for USDA FoodData Central. Unset: a non-Korean barcode uses Open
   *  Food Facts only and a non-Korean search answers 503 server_not_configured; Korean requests keep their own sources. */
  USDA_API_KEY?: string;
  /** Secret (nutrition N12): the user's data.go.kr key — 식품영양성분DB (brand products in a Korean search; report
   *  numbers → foods) and Food QR. Unset: a Korean search uses the built-in representative items only, and a Korean
   *  barcode skips Food QR and the report-number lookup. Travels in URLs, which are never logged. */
  MFDS_API_KEY?: string;
  /** Secret (nutrition N12): the user's 식품안전나라 key for C005 (barcode → report number). Unset: C005 is skipped. */
  FOODSAFETY_API_KEY?: string;
}

/** What the handler takes from the outside world, so tests can replace it. */
export interface Deps {
  now: () => number;
  fetch: typeof fetch;
  random: (length: number) => Uint8Array;
  /** Test seam only (absent in production): awaited at named points so a test can interleave another request. */
  pause?: (point: "before-session") => Promise<void>;
  /** Test seam only: the OpenAI deadline (default OPENAI_TIMEOUT_MS). */
  openAITimeoutMs?: number;
}

export const liveDeps: Deps = {
  now: () => Date.now(),
  fetch: (input, init) => fetch(input, init),
  random: (length) => crypto.getRandomValues(new Uint8Array(length)),
};
