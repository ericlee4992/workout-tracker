// Tester-feedback 03: the pure parts of testflight-feedback.mjs — arguments, the config check, the App Store Connect
// token, turning API pages into submissions, merging, lookup and download names — kept apart so `node --test` runs them
// with no key, no network and no files (scripts/testflight-feedback.node-test.mjs).
import { createSign } from "node:crypto";

export const API_ORIGIN = "https://api.appstoreconnect.apple.com";
export const MAX_LIMIT = 500;
/** Apple refuses a token that lives longer than 20 minutes; 15 leaves room for clock drift. */
export const TOKEN_LIFETIME_S = 15 * 60;

/** The API's two kinds of TestFlight feedback, by the short name the script prints. */
export const KINDS = {
  screenshot: { type: "betaFeedbackScreenshotSubmissions" },
  crash: { type: "betaFeedbackCrashSubmissions" },
};

/** Submission IDs are base64url-like ("AbC_d-…"): letters, digits, "_" and "-", so they can start with "-". */
const ID = /^[A-Za-z0-9_-]{1,100}$/;
export const isSubmissionId = (id) => typeof id === "string" && ID.test(id);

const WITH_ID = new Set(["show", "screenshot", "crashlog"]);
const COMMANDS = new Set(["list", "prune", ...WITH_ID]);

/**
 * `<command> [<id>] [options]`. The ID is always the word right after show/screenshot/crashlog and is never read as an
 * option, because an ID may start with "-". `--limit N` belongs to list (1–500, default 20), `--print` to crashlog.
 * Returns `{ command, id, limit, print }` or `{ problem }`.
 */
export function parseArgs(argv) {
  const [command, ...words] = argv;
  if (!COMMANDS.has(command)) return { problem: "usage" };
  let id;
  if (WITH_ID.has(command)) {
    id = words.shift();
    if (!isSubmissionId(id)) return { problem: "Give the submission ID shown by `list`." };
  }
  let limit = 20;
  let print = false;
  while (words.length > 0) {
    const word = words.shift();
    if (word === "--limit" && command === "list") {
      const value = words.shift() ?? "";
      limit = /^\d+$/.test(value) ? Number(value) : NaN;
      if (!(limit >= 1 && limit <= MAX_LIMIT)) return { problem: `--limit is 1–${MAX_LIMIT}` };
    } else if (word === "--print" && command === "crashlog") {
      print = true;
    } else {
      return { problem: `Unknown argument for ${command}: ${word}` };
    }
  }
  return { command, id, limit, print };
}

/**
 * ~/.appstoreconnect/stacked.json, parsed: `{ keyId, issuerId, appId }`, or an Error naming the field that is missing
 * or malformed — never its value (the repository is public, and these messages end up in logs and chats).
 */
export function checkConfig(raw, file) {
  const fail = (what) => new Error(`${file}: ${what}. It holds {"keyId", "issuerId", "appId"} (server/README → ` +
    "Reading TestFlight feedback).");
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return fail("not a JSON object");
  const { keyId, issuerId, appId } = raw;
  if (typeof keyId !== "string" || !/^[A-Z0-9]{10}$/.test(keyId)) return fail("keyId is missing or not a 10-character Key ID");
  if (typeof issuerId !== "string" || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(issuerId)) {
    return fail("issuerId is missing or not a UUID");
  }
  if (typeof appId !== "string" || !/^\d{1,20}$/.test(appId)) return fail("appId is missing or not the app's numeric Apple ID (a string)");
  return { keyId, issuerId, appId };
}

const b64url = (value) => Buffer.from(typeof value === "string" ? value : JSON.stringify(value)).toString("base64url");

/** The token's header and claims, as Apple documents them for team keys (ES256, `kid`, `aud`, ≤ 20 minutes). */
export function tokenParts({ keyId, issuerId, nowSeconds }) {
  return {
    header: { alg: "ES256", kid: keyId, typ: "JWT" },
    claims: { iss: issuerId, iat: nowSeconds, exp: nowSeconds + TOKEN_LIFETIME_S, aud: "appstoreconnect-v1" },
  };
}

/** A signed token. `key` is a KeyObject for the .p8's P-256 private key; the signature is JOSE's raw r‖s form. */
export function signToken({ keyId, issuerId, key, nowSeconds }) {
  const { header, claims } = tokenParts({ keyId, issuerId, nowSeconds });
  const signingInput = `${b64url(header)}.${b64url(claims)}`;
  const signature = createSign("SHA256").update(signingInput).sign({ key, dsaEncoding: "ieee-p1363" });
  return `${signingInput}.${signature.toString("base64url")}`;
}

/**
 * `links.next` of a page, or null on the last one. The token is only ever sent to the API itself, so a next link that
 * points anywhere else is refused rather than followed.
 */
export function nextPageUrl(page) {
  const next = page?.links?.next;
  if (!next) return null;
  if (new URL(next).origin !== API_ORIGIN) throw new Error("App Store Connect's next-page link points outside the API.");
  return next;
}

/**
 * One list page's submissions of one kind, with their build and tester looked up in `included` by exact type and ID
 * (never "the first build"). A record of another type, or a page without a `data` list, means the endpoint answered
 * something unexpected: refused, so it is never read as "no submissions" (which would let the clean-up delete copies).
 */
export function submissionsFromPage(page, kind) {
  const { type } = KINDS[kind];
  if (!Array.isArray(page?.data)) throw new Error(`App Store Connect's ${kind} list came back without its data.`);
  const included = new Map((page.included ?? []).map((r) => [`${r.type}/${r.id}`, r]));
  const related = (item, name, relType) => {
    const ref = item.relationships?.[name]?.data;
    return ref && ref.type === relType ? included.get(`${relType}/${ref.id}`) ?? null : null;
  };
  return page.data.map((item) => {
    if (item.type !== type || !isSubmissionId(item.id)) {
      throw new Error(`App Store Connect returned a ${item.type} where a ${type} was expected.`);
    }
    const a = item.attributes ?? {};
    const build = related(item, "build", "builds");
    const tester = related(item, "tester", "betaTesters");
    const name = [tester?.attributes?.firstName, tester?.attributes?.lastName].filter(Boolean).join(" ");
    const created = Date.parse(a.createdDate);
    return {
      id: item.id,
      kind,
      created: Number.isFinite(created) ? created : null,
      build: build?.attributes?.version ?? null,
      testerName: name || null,
      email: tester?.attributes?.email || a.email || null,
      device: a.deviceModel ?? null,
      os: a.osVersion ?? null,
      comment: typeof a.comment === "string" ? a.comment : "",
      screenshots: kind === "screenshot" && Array.isArray(a.screenshots) ? a.screenshots : [],
      attributes: a,
    };
  });
}

/** Newest first; an unknown time sorts last; equal times by ID, so the order never depends on which list came first. */
export function compareNewestFirst(x, y) {
  const tx = x.created ?? -Infinity;
  const ty = y.created ?? -Infinity;
  if (tx !== ty) return ty - tx;
  return x.id < y.id ? -1 : x.id > y.id ? 1 : x.kind < y.kind ? -1 : x.kind > y.kind ? 1 : 0;
}

/** The newest `limit` of both kinds together. Each input may be in any order: the merge sorts. */
export function mergeNewestFirst(lists, limit) {
  return lists.flat().sort(compareNewestFirst).slice(0, limit);
}

/**
 * The submission with exactly this ID among complete lists of both kinds, or null. The single-resource endpoints cannot
 * answer this: they return any submission under whichever kind's URL was asked, relabelled with that kind (checked
 * against the live API, 2026-11-29). Two matches would mean one ID in both kinds: refused rather than guessed.
 */
export function findSubmission(rows, id) {
  const matches = rows.filter((r) => r.id === id);
  if (matches.length > 1) throw new Error(`ID ${id} is both a ${matches.map((m) => m.kind).join(" and a ")} submission.`);
  return matches[0] ?? null;
}

/** A screenshot's download name: `testflight-<id>.<n>.<ext>` (n from 1). "." cannot occur in an ID, so it splits back. */
export function screenshotFileName(id, index, contentType, url) {
  const byType = { "image/jpeg": "jpg", "image/jpg": "jpg", "image/png": "png", "image/heic": "heic" }[
    (contentType ?? "").split(";")[0].trim().toLowerCase()];
  // "jpeg" is written as "jpg", so every name this makes is one submissionIdOfDownload reads back (codex-review-03 #1).
  const byPath = /\.(jpe?g|png|heic)$/i.exec(new URL(url).pathname)?.[1]?.toLowerCase().replace("jpeg", "jpg");
  return `testflight-${id}.${index + 1}.${byType ?? byPath ?? "jpg"}`;
}

export const crashLogFileName = (id) => `testflight-${id}.crash.ips`;

/** The submission ID a TestFlight download belongs to, or null for any other name. */
export function submissionIdOfDownload(name) {
  const match = /^testflight-([A-Za-z0-9_-]{1,100})\.(?:\d+\.(?:jpe?g|png|heic)|crash\.ips)$/.exec(name);
  return match ? match[1] : null;
}

/**
 * TestFlight downloads whose submission is in neither complete list. Only call this with lists fetched to the end
 * without error: a failed or partial fetch proves nothing, and those copies wait for the 15-day clean-up instead.
 * A name that does not parse is left for that clean-up too.
 */
export function goneDownloads(names, liveIds) {
  return names.filter((name) => {
    const id = submissionIdOfDownload(name);
    return id !== null && !liveIds.has(id);
  });
}

export function firstLine(text, max = 100) {
  const line = (text ?? "").split(/\r\n|[\n\r\u2028\u2029]/)[0].trim();
  if (!line) return "(no comment)";
  const chars = [...line];
  return chars.length > max ? `${chars.slice(0, max).join("")}…` : line;
}

export function newYorkTime(ms) {
  return ms === null ? "(unknown time)" : new Date(ms).toLocaleString("en-US", { timeZone: "America/New_York" });
}

export function testerLabel(row) {
  if (row.testerName && row.email) return `${row.testerName} <${row.email}>`;
  return row.testerName ?? row.email ?? "(unknown tester)";
}

/** `list`'s two lines for one submission. */
export function listEntry(row) {
  const device = [row.device, row.os && `iOS ${row.os}`].filter(Boolean).join(" · ") || "(unknown device)";
  return [
    `${row.id}  ${newYorkTime(row.created)}  ${row.kind.padEnd(10)}  build ${(row.build ?? "?").padEnd(4)}  ` +
      `${row.screenshots.length > 0 ? "📎" : "  "}  ${row.testerName ?? row.email ?? "(unknown tester)"}  ${device}`,
    `    ${firstLine(row.comment)}`,
  ];
}
