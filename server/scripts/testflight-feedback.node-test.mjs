// Tester-feedback 03: testflight-feedback.mjs's pure parts and the download clean-up it shares with feedback.mjs.
// `npm run test:scripts`; plain `node --test` with fake IDs, a generated key, a temporary folder and no network.
import assert from "node:assert/strict";
import { createPublicKey, generateKeyPairSync, verify } from "node:crypto";
import { mkdtempSync, readdirSync, rmSync, utimesSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { test } from "node:test";
import { DOWNLOAD_PRUNE_AGE_MS, isTestflightDownload, pruneExpiredDownloads } from "./feedback-downloads.mjs";
import {
  TOKEN_LIFETIME_S, checkConfig, compareNewestFirst, crashLogFileName, findSubmission, firstLine, goneDownloads,
  listEntry, mergeNewestFirst, nextPageUrl, parseArgs, screenshotFileName, signToken, submissionIdOfDownload,
  submissionsFromPage, tokenParts,
} from "./testflight-feedback-lib.mjs";

const CONFIG = { keyId: "ABCDE12345", issuerId: "11111111-2222-4333-8444-555555555555", appId: "1234567890" };
const decode = (part) => JSON.parse(Buffer.from(part, "base64url").toString("utf8"));

test("arguments: the ID is the word after the command even when it starts with '-'", () => {
  assert.deepEqual(parseArgs(["show", "-AbC_d-eF"]), { command: "show", id: "-AbC_d-eF", limit: 20, print: false });
  assert.deepEqual(parseArgs(["crashlog", "--x_Y", "--print"]), { command: "crashlog", id: "--x_Y", limit: 20, print: true });
  assert.deepEqual(parseArgs(["screenshot", "_a-1"]), { command: "screenshot", id: "_a-1", limit: 20, print: false });
});

test("arguments: --limit is list's, 1–500, digits only; --print is crashlog's; anything else is refused", () => {
  assert.equal(parseArgs(["list"]).limit, 20);
  assert.equal(parseArgs(["list", "--limit", "500"]).limit, 500);
  for (const bad of ["0", "501", "-1", "1.5", "1e2", "", " 5", "abc"]) {
    assert.ok(parseArgs(["list", "--limit", bad]).problem, `--limit ${JSON.stringify(bad)}`);
  }
  assert.ok(parseArgs(["list", "--limit"]).problem);
  assert.ok(parseArgs(["list", "--print"]).problem);
  assert.ok(parseArgs(["show", "abc", "--limit", "5"]).problem);
  assert.ok(parseArgs(["show", "abc", "extra"]).problem);
  assert.ok(parseArgs(["prune", "--local"]).problem);
});

test("arguments: a missing or malformed ID and an unknown command are refused", () => {
  assert.ok(parseArgs(["show"]).problem);
  for (const id of ["a/b", "a.b", "../x", "a b", "a?b=c", "é", "x".repeat(101)]) {
    assert.ok(parseArgs(["show", id]).problem, id);
  }
  assert.equal(parseArgs([]).problem, "usage");
  assert.equal(parseArgs(["delete", "abc"]).problem, "usage");
});

test("config: the three IDs are checked, and a problem names the field, never its value", () => {
  assert.deepEqual(checkConfig({ ...CONFIG, extra: 1 }, "f.json"), CONFIG);
  for (const [field, value] of [
    ["keyId", "abcde12345"], ["keyId", "ABC"], ["issuerId", "not-a-uuid"], ["appId", 1234567890], ["appId", "12a"],
  ]) {
    const result = checkConfig({ ...CONFIG, [field]: value }, "f.json");
    assert.ok(result instanceof Error, `${field}=${value}`);
    assert.match(result.message, new RegExp(field));
    assert.ok(!result.message.includes(String(value)), result.message);
  }
  for (const raw of [null, [], "x"]) assert.ok(checkConfig(raw, "f.json") instanceof Error);
  const missing = checkConfig({ keyId: CONFIG.keyId }, "f.json");
  assert.ok(missing instanceof Error && !missing.message.includes(CONFIG.keyId));
});

test("token: ES256 header with kid, Apple's claims, at most 20 minutes, and a signature the public key verifies", () => {
  const { header, claims } = tokenParts({ ...CONFIG, nowSeconds: 1_000_000 });
  assert.deepEqual(header, { alg: "ES256", kid: CONFIG.keyId, typ: "JWT" });
  assert.deepEqual(claims, { iss: CONFIG.issuerId, iat: 1_000_000, exp: 1_000_000 + TOKEN_LIFETIME_S, aud: "appstoreconnect-v1" });
  assert.ok(TOKEN_LIFETIME_S > 0 && TOKEN_LIFETIME_S <= 20 * 60);

  const { privateKey } = generateKeyPairSync("ec", { namedCurve: "prime256v1" });
  const jwt = signToken({ ...CONFIG, key: privateKey, nowSeconds: 1_000_000 });
  const [h, c, s] = jwt.split(".");
  assert.deepEqual(decode(h), header);
  assert.deepEqual(decode(c), claims);
  const signature = Buffer.from(s, "base64url");
  assert.equal(signature.length, 64, "JOSE r‖s, not DER");
  assert.ok(verify("SHA256", Buffer.from(`${h}.${c}`), { key: createPublicKey(privateKey), dsaEncoding: "ieee-p1363" }, signature));
});

test("next page: followed on the API, refused anywhere else, null at the end", () => {
  assert.equal(nextPageUrl({ links: {} }), null);
  assert.equal(nextPageUrl({}), null);
  const next = "https://api.appstoreconnect.apple.com/v1/apps/1/betaFeedbackCrashSubmissions?cursor=AB";
  assert.equal(nextPageUrl({ links: { next } }), next);
  for (const elsewhere of ["https://example.com/v1/x", "http://api.appstoreconnect.apple.com/v1/x",
    "https://api.appstoreconnect.apple.com.example.com/v1/x"]) {
    assert.throws(() => nextPageUrl({ links: { next: elsewhere } }), /outside/, elsewhere);
  }
});

function page(type, items, included = []) {
  return { data: items.map((i) => ({ type, ...i })), included };
}

const builds = [
  { type: "builds", id: "b17", attributes: { version: "17" } },
  { type: "builds", id: "b18", attributes: { version: "18" } },
];
const testers = [
  { type: "betaTesters", id: "t1", attributes: { firstName: "Ann", lastName: "Lee", email: "ann@example.com" } },
  { type: "betaTesters", id: "t2", attributes: { firstName: "Bo", lastName: null, email: "bo@example.com" } },
];
const rel = (build, tester) => ({
  build: { data: build && { type: "builds", id: build } },
  tester: { data: tester && { type: "betaTesters", id: tester } },
});

test("a page's build and tester are each submission's own, by exact type and ID", () => {
  const rows = submissionsFromPage(page("betaFeedbackScreenshotSubmissions", [
    { id: "s1", attributes: { createdDate: "2026-11-28T10:00:00.000Z", comment: "one\ntwo", screenshots: [{ url: "https://x.apple.com/a.jpg" }], deviceModel: "iPhone18,1", osVersion: "26.1" }, relationships: rel("b18", "t2") },
    { id: "s2", attributes: { createdDate: "2026-11-27T10:00:00.000Z", comment: null, screenshots: [] }, relationships: rel("b17", "t1") },
  ], [...builds, ...testers, { type: "apps", id: "b18", attributes: { version: "wrong" } }]), "screenshot");
  assert.deepEqual(rows.map((r) => [r.id, r.kind, r.build, r.testerName, r.email]), [
    ["s1", "screenshot", "18", "Bo", "bo@example.com"],
    ["s2", "screenshot", "17", "Ann Lee", "ann@example.com"],
  ]);
  assert.equal(rows[0].screenshots.length, 1);
  assert.equal(rows[1].comment, "");
  assert.equal(rows[0].created, Date.parse("2026-11-28T10:00:00.000Z"));
});

test("a missing build or tester, a bad date and a crash's screenshots are handled, not guessed", () => {
  const [row] = submissionsFromPage(page("betaFeedbackCrashSubmissions", [
    { id: "c1", attributes: { createdDate: "nonsense", email: "fallback@example.com", screenshots: [{ url: "u" }] }, relationships: rel(null, "t9") },
  ], builds), "crash");
  assert.deepEqual([row.build, row.testerName, row.email, row.created, row.screenshots], [null, null, "fallback@example.com", null, []]);
  assert.equal(listEntry(row)[1], "    (no comment)");
  assert.match(listEntry(row)[0], /build \?/);
});

test("a record of the other kind (or a bad ID) in a page is refused", () => {
  assert.throws(() => submissionsFromPage(page("betaFeedbackScreenshotSubmissions", [{ id: "x" }]), "crash"), /expected/);
  assert.throws(() => submissionsFromPage(page("betaFeedbackCrashSubmissions", [{ id: "../x" }]), "crash"), /expected/);
});

test("a page without a data list is an error, never an empty list (the clean-up would read it as all gone)", () => {
  for (const bad of [{}, { data: null }, { data: {} }, null, { errors: [{ status: "500" }] }]) {
    assert.throws(() => submissionsFromPage(bad, "screenshot"), /without its data/, JSON.stringify(bad));
  }
  assert.deepEqual(submissionsFromPage({ data: [] }, "crash"), []);
});

const row = (id, kind, created) => ({ id, kind, created, screenshots: [], comment: "" });

test("merge: newest first across both kinds, unknown times last, equal times by ID, then the limit", () => {
  const screenshots = [row("s-old", "screenshot", 100), row("s-new", "screenshot", 300)];
  const crashes = [row("c-mid", "crash", 200), row("c-none", "crash", null), row("a-tie", "crash", 300)];
  assert.deepEqual(mergeNewestFirst([screenshots, crashes], 10).map((r) => r.id), ["a-tie", "s-new", "c-mid", "s-old", "c-none"]);
  assert.deepEqual(mergeNewestFirst([crashes, screenshots], 2).map((r) => r.id), ["a-tie", "s-new"]);
  assert.deepEqual(mergeNewestFirst([[], []], 5), []);
  assert.equal(compareNewestFirst(row("x", "crash", 1), row("x", "screenshot", 1)), -1);
});

test("lookup: the exact ID only; a prefix or another case is not a match; one ID in both kinds is refused", () => {
  const rows = [row("AbC", "screenshot", 1), row("AbCd", "crash", 2)];
  assert.equal(findSubmission(rows, "AbC").kind, "screenshot");
  assert.equal(findSubmission(rows, "AbCd").kind, "crash");
  assert.equal(findSubmission(rows, "abc"), null);
  assert.equal(findSubmission(rows, "Ab"), null);
  assert.throws(() => findSubmission([...rows, row("AbC", "crash", 3)], "AbC"), /both/);
});

test("download names round-trip to their submission ID, also for IDs with '-' and digits", () => {
  const url = "https://tf-feedback.itunes.apple.com/x/y.jpg?sig=1";
  for (const id of ["AbC-3", "-x_1", "Z9"]) {
    const shot = screenshotFileName(id, 1, "image/png", url);
    assert.equal(shot, `testflight-${id}.2.png`);
    assert.equal(submissionIdOfDownload(shot), id);
    assert.equal(submissionIdOfDownload(crashLogFileName(id)), id);
    assert.ok(isTestflightDownload(shot) && isTestflightDownload(crashLogFileName(id)));
  }
  assert.equal(screenshotFileName("a", 0, "", url), "testflight-a.1.jpg");
  assert.equal(screenshotFileName("a", 0, "application/octet-stream", "https://x.apple.com/p.heic"), "testflight-a.1.heic");
  for (const other of ["11111111-1111-4111-8111-111111111111.jpg", "testflight-a.jpg", "testflight-a.1.exe", "testflight-.1.jpg"]) {
    assert.equal(submissionIdOfDownload(other), null, other);
  }
  assert.ok(!isTestflightDownload("11111111-1111-4111-8111-111111111111.jpg"));
});

test("every screenshot name made round-trips and is deleted once gone, whatever the type and URL (codex-review-03 #1)", () => {
  const types = ["image/jpeg", "image/jpg", "IMAGE/JPEG; charset=x", "image/png", "image/heic", "image/webp", "", null];
  const urls = ["https://x.apple.com/a.jpeg", "https://x.apple.com/a.JPEG", "https://x.apple.com/a.jpg",
    "https://x.apple.com/a.png", "https://x.apple.com/a.heic", "https://x.apple.com/a", "https://x.apple.com/a.jpeg?s=1"];
  for (const type of types) {
    for (const url of urls) {
      const name = screenshotFileName("Fake-ID_1", 0, type, url);
      assert.equal(submissionIdOfDownload(name), "Fake-ID_1", `${type} ${url} → ${name}`);
      assert.deepEqual(goneDownloads([name], new Set()), [name], name);
      assert.deepEqual(goneDownloads([name], new Set(["Fake-ID_1"])), [], name);
    }
  }
  assert.equal(screenshotFileName("a", 0, "image/jpg", "https://x.apple.com/p.jpeg"), "testflight-a.1.jpg");
  assert.equal(screenshotFileName("a", 0, "image/webp", "https://x.apple.com/p.jpeg"), "testflight-a.1.jpg");
  // A .jpeg name from anywhere (an older run, a hand copy) is still recognised.
  assert.equal(submissionIdOfDownload("testflight-a.1.jpeg"), "a");
});

test("gone downloads: only TestFlight copies whose submission is not listed; unparsable names stay", () => {
  const names = ["testflight-live.1.jpg", "testflight-live.crash.ips", "testflight-gone.1.jpg", "testflight-gone.crash.ips",
    "testflight-weird", "11111111-1111-4111-8111-111111111111.jpg"];
  assert.deepEqual(goneDownloads(names, new Set(["live"])), ["testflight-gone.1.jpg", "testflight-gone.crash.ips"]);
  assert.deepEqual(goneDownloads(names, new Set(["live", "gone"])), []);
});

test("first line: the comment's first line, trimmed, at most 100 characters (not bytes), or (no comment)", () => {
  assert.equal(firstLine("  hello \nworld"), "hello");
  assert.equal(firstLine("a\r\nb"), "a");
  assert.equal(firstLine("a\u2028b"), "a");
  assert.equal(firstLine(""), "(no comment)");
  assert.equal(firstLine(null), "(no comment)");
  assert.equal(firstLine("\nsecond"), "(no comment)");
  assert.equal(firstLine("😀".repeat(100)), "😀".repeat(100));
  assert.equal(firstLine("😀".repeat(101)), `${"😀".repeat(100)}…`);
});

test("shared clean-up: copies 15 days old or more go whichever script saved them; the rest are returned", () => {
  const dir = mkdtempSync(path.join(os.tmpdir(), "feedback-downloads-"));
  try {
    const now = Date.now();
    const files = {
      "11111111-1111-4111-8111-111111111111.jpg": now - DOWNLOAD_PRUNE_AGE_MS,          // in-app, exactly 15 days
      "22222222-2222-4222-8222-222222222222.png": now - DOWNLOAD_PRUNE_AGE_MS + 60_000, // in-app, just under
      "testflight-old.1.jpg": now - DOWNLOAD_PRUNE_AGE_MS - 1000,
      "testflight-new.crash.ips": now - 1000,
    };
    for (const [name, mtime] of Object.entries(files)) {
      writeFileSync(path.join(dir, name), "x");
      utimesSync(path.join(dir, name), new Date(mtime), new Date(mtime));
    }
    const kept = pruneExpiredDownloads(dir, now).sort();
    assert.deepEqual(kept, ["22222222-2222-4222-8222-222222222222.png", "testflight-new.crash.ips"]);
    assert.deepEqual(readdirSync(dir).sort(), kept);
    // What each script then checks against its own source: never the other's files.
    assert.deepEqual(kept.filter((n) => !isTestflightDownload(n)), ["22222222-2222-4222-8222-222222222222.png"]);
    assert.deepEqual(goneDownloads(kept, new Set()), ["testflight-new.crash.ips"]);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
  assert.deepEqual(pruneExpiredDownloads(path.join(os.tmpdir(), "no-such-feedback-folder-xyz")), []);
});
