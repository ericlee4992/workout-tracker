#!/usr/bin/env node
// Tester-feedback 03: read TestFlight's own feedback — screenshot feedback and crash reports testers send from the
// TestFlight app — through the App Store Connect API. In-app feedback (Profile → Send Feedback) is feedback.mjs's.
// Read-only: it only sends GET requests and writes nothing to App Store Connect. The only files it writes are the
// downloads you ask for, always into server/.feedback (git-ignored), named testflight-<id>.….
//
//   node scripts/testflight-feedback.mjs list [--limit 20]
//   node scripts/testflight-feedback.mjs show <id>
//   node scripts/testflight-feedback.mjs screenshot <id>
//   node scripts/testflight-feedback.mjs crashlog <id> [--print]   (saves it; --print writes it to stdout instead)
//   node scripts/testflight-feedback.mjs prune                     (only the download clean-up)
//
// Configuration lives outside the repository (the repository is public): ~/.appstoreconnect/stacked.json holds
// {"keyId", "issuerId", "appId"} and the key is ~/.appstoreconnect/private_keys/AuthKey_<keyId>.p8 (server/README →
// Reading TestFlight feedback). Never print, log or commit those values or the token.
//
// Every run first applies feedback.mjs's clean-up (feedback-downloads.mjs): downloads 15 days old or more go, then the
// TestFlight ones whose submission App Store Connect no longer lists. Feedback is tester data: keep it out of the
// repository, issues and chats.
import { createPrivateKey } from "node:crypto";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { isTestflightDownload, pruneExpiredDownloads, removeDownload } from "./feedback-downloads.mjs";
import {
  API_ORIGIN, KINDS, checkConfig, crashLogFileName, findSubmission, goneDownloads, listEntry, mergeNewestFirst,
  newYorkTime, nextPageUrl, parseArgs, screenshotFileName, signToken, submissionsFromPage, testerLabel,
} from "./testflight-feedback-lib.mjs";

const serverDir = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const downloads = path.join(serverDir, ".feedback");
const configDir = path.join(os.homedir(), ".appstoreconnect");
const configFile = path.join(configDir, "stacked.json");
/** A guard against a next link that never ends; at 200 a page this is 20,000 submissions of one kind. */
const MAX_PAGES = 100;

const USAGE = "Usage: node scripts/testflight-feedback.mjs list [--limit N] | show <id> | screenshot <id> | " +
  "crashlog <id> [--print] | prune";

class Stop extends Error {
  constructor(message, code = 1) { super(message); this.code = code; }
}

function loadConfig() {
  let raw;
  try {
    raw = JSON.parse(readFileSync(configFile, "utf8"));
  } catch (error) {
    throw new Stop(error.code === "ENOENT"
      ? `No App Store Connect configuration: create ${configFile} (mode 600) with {"keyId", "issuerId", "appId"} ` +
        "(server/README → Reading TestFlight feedback)."
      : `${configFile} is not readable JSON.`, 2);
  }
  const config = checkConfig(raw, configFile);
  if (config instanceof Error) throw new Stop(config.message, 2);
  const keyFile = path.join(configDir, "private_keys", `AuthKey_${config.keyId}.p8`);
  let key;
  try {
    key = createPrivateKey(readFileSync(keyFile));
  } catch (error) {
    throw new Stop(error.code === "ENOENT"
      ? `The API key is missing: ${path.join(configDir, "private_keys")}/AuthKey_<keyId>.p8 for the keyId in ${configFile}.`
      : "The API key file could not be read as a private key.", 2);
  }
  return { ...config, key };
}

let config;
let token = { value: null, until: 0 };

function bearer() {
  const now = Math.floor(Date.now() / 1000);
  if (now >= token.until) {
    token = { value: signToken({ ...config, nowSeconds: now }), until: now + 10 * 60 };
  }
  return token.value;
}

/** One GET against the API (a path, or a next link already checked to be on the API). Any failure stops the run. */
async function api(pathOrUrl) {
  const url = pathOrUrl.startsWith("/") ? `${API_ORIGIN}${pathOrUrl}` : pathOrUrl;
  if (new URL(url).origin !== API_ORIGIN) throw new Stop("Refused to send the token outside App Store Connect's API.");
  let response;
  try {
    response = await fetch(url, { headers: { Authorization: `Bearer ${bearer()}` } });
  } catch (error) {
    throw new Stop(`Could not reach App Store Connect: ${error.cause?.code ?? error.message}`);
  }
  if (response.ok) return response.json();
  let detail = "";
  try { detail = (await response.json()).errors?.[0]?.detail ?? ""; } catch { /* not JSON */ }
  const hint = {
    401: "the key was refused: check keyId and issuerId in the configuration, and that the key is not revoked",
    403: "the key's role may not read this",
    404: "not found: check appId in the configuration",
    429: "App Store Connect's rate limit: try again in a while",
  }[response.status] ?? "App Store Connect answered with an error";
  throw new Stop(`${response.status} — ${hint}.${detail ? ` (${detail})` : ""}`);
}

/**
 * Submissions of one kind, newest first, following `links.next` until `max` are in or the list ends. `complete` is true
 * only when the last page was reached: only then may an ID missing from it be called gone.
 */
async function fetchKind(kind, max = Infinity) {
  const pageSize = Math.min(200, max);
  let url = `/v1/apps/${config.appId}/${KINDS[kind].type}?include=build,tester&sort=-createdDate&limit=${pageSize}`;
  const rows = [];
  const totals = [];
  for (let pages = 0; url && rows.length < max; pages += 1) {
    if (pages === MAX_PAGES) throw new Stop(`More than ${MAX_PAGES} pages of ${kind} submissions; stopped.`);
    const page = await api(url);
    rows.push(...submissionsFromPage(page, kind));
    totals.push(page.meta?.paging?.total);
    url = nextPageUrl(page);
  }
  return { rows, complete: url === null, total: Number.isInteger(totals[0]) ? totals[0] : null };
}

/** Both kinds in full: what a lookup by ID and the clean-up need. */
async function fetchEverything() {
  const [screenshots, crashes] = await Promise.all([fetchKind("screenshot"), fetchKind("crash")]);
  return [...screenshots.rows, ...crashes.rows];
}

/**
 * Deletes TestFlight downloads whose submission is in neither complete list. `everything` is given when the caller
 * already fetched both lists in full; otherwise they are fetched here, and only if a TestFlight download is left. A
 * failure keeps the files (an error is not proof they are gone) and never fails the command. App Store Connect has been
 * reported to stop listing new submissions at times; a copy deleted early because of that is the safe direction.
 */
async function pruneGone(names, everything) {
  const ours = names.filter(isTestflightDownload);
  if (ours.length === 0) return;
  let rows = everything;
  if (!rows) {
    try {
      if (!config) config = loadConfig();
      rows = await fetchEverything();
    } catch (error) {
      console.error(`Could not check TestFlight downloads against App Store Connect (${error.message}); kept them for the next run.`);
      return;
    }
  }
  const live = new Set(rows.map((r) => r.id));
  for (const name of goneDownloads(ours, live)) removeDownload(downloads, name, "its submission is gone");
}

async function lookUp(id) {
  const everything = await fetchEverything();
  const row = findSubmission(everything, id);
  return { row, everything };
}

function saveDownload(name, bytes) {
  mkdirSync(downloads, { recursive: true, mode: 0o700 });
  const file = path.join(downloads, name);
  writeFileSync(file, bytes, { mode: 0o600 });
  return file;
}

function showDetails(row) {
  const a = row.attributes;
  const lines = [
    `${row.kind === "crash" ? "Crash report" : "Screenshot feedback"} · ${newYorkTime(row.created)} (New York)` +
      `${a.timeZone ? ` · tester's time zone ${a.timeZone}` : ""}`,
    `From: ${testerLabel(row)}`,
    `Build ${row.build ?? "?"}${a.buildBundleId ? ` (${a.buildBundleId})` : ""} · ${a.deviceModel ?? "?"} · ` +
      `${a.devicePlatform ?? "iOS"} ${a.osVersion ?? "?"}${a.architecture ? ` · ${a.architecture}` : ""}`,
  ];
  const facts = [
    a.locale && `locale ${a.locale}`,
    a.connectionType && `connection ${a.connectionType}`,
    Number.isFinite(a.batteryPercentage) && `battery ${a.batteryPercentage}%`,
    Number.isFinite(a.diskBytesAvailable) && Number.isFinite(a.diskBytesTotal) &&
      `disk ${(a.diskBytesAvailable / 1e9).toFixed(1)} of ${(a.diskBytesTotal / 1e9).toFixed(1)} GB free`,
    Number.isFinite(a.appUptimeInMilliseconds) && `app up ${Math.round(a.appUptimeInMilliseconds / 1000)} s`,
    a.pairedAppleWatch && "paired Apple Watch",
  ].filter(Boolean);
  if (facts.length > 0) lines.push(facts.join(" · "));
  if (row.kind === "crash") {
    lines.push(`Crash log: fetch it with \`crashlog ${row.id}\``);
  } else if (row.screenshots.length > 0) {
    const until = row.screenshots.map((s) => Date.parse(s.expirationDate)).filter(Number.isFinite);
    lines.push(`Screenshots: ${row.screenshots.length}` +
      `${until.length > 0 ? `, links valid until ${newYorkTime(Math.min(...until))}` : ""} — fetch with \`screenshot ${row.id}\``);
  } else {
    lines.push("No screenshot");
  }
  lines.push("", row.comment || "(no comment)");
  return lines.join("\n");
}

async function downloadScreenshots(row) {
  if (row.kind !== "screenshot") throw new Stop("That is a crash report; it has no screenshots (try `crashlog`).");
  if (row.screenshots.length === 0) throw new Stop("That feedback has no screenshot.");
  let saved = 0;
  for (const [index, shot] of row.screenshots.entries()) {
    const url = new URL(shot.url);
    // Pre-signed links, fetched without the token (it is only ever sent to the API).
    if (url.protocol !== "https:" || !(url.hostname === "apple.com" || url.hostname.endsWith(".apple.com"))) {
      console.error(`Screenshot ${index + 1}: its link is not on apple.com; skipped.`);
      continue;
    }
    const expires = Date.parse(shot.expirationDate);
    if (Number.isFinite(expires) && expires <= Date.now()) {
      console.error(`Screenshot ${index + 1}: its link expired ${newYorkTime(expires)}; open App Store Connect → TestFlight → Feedback.`);
      continue;
    }
    let response;
    try {
      response = await fetch(url, { redirect: "error" });
    } catch (error) {
      console.error(`Screenshot ${index + 1}: could not download (${error.cause?.code ?? error.message}).`);
      continue;
    }
    const type = response.headers.get("content-type") ?? "";
    if (!response.ok || !type.startsWith("image/")) {
      console.error(`Screenshot ${index + 1}: download failed (${response.status}${response.ok ? `, ${type || "no type"}` : ""}).`);
      continue;
    }
    console.log(saveDownload(screenshotFileName(row.id, index, type, shot.url), Buffer.from(await response.arrayBuffer())));
    saved += 1;
  }
  if (saved === 0) throw new Stop("No screenshot was saved.");
  if (saved < row.screenshots.length) process.exitCode = 1;
}

async function crashLog(row, print) {
  if (row.kind !== "crash") throw new Stop("That is screenshot feedback; it has no crash log (try `screenshot`).");
  const log = await api(`/v1/betaFeedbackCrashSubmissions/${row.id}/crashLog`);
  const text = log?.data?.attributes?.logText;
  if (typeof text !== "string" || text.length === 0) throw new Stop("App Store Connect has no crash log text for it (yet).");
  if (print) process.stdout.write(text.endsWith("\n") ? text : `${text}\n`);
  else console.log(saveDownload(crashLogFileName(row.id), text));
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.problem) throw new Stop(args.problem === "usage" ? USAGE : args.problem, 2);
  const left = pruneExpiredDownloads(downloads);
  if (args.command === "prune") return pruneGone(left);

  config = loadConfig();
  if (args.command === "list") {
    const [screenshots, crashes] = await Promise.all([fetchKind("screenshot", args.limit), fetchKind("crash", args.limit)]);
    const rows = mergeNewestFirst([screenshots.rows, crashes.rows], args.limit);
    for (const row of rows) for (const line of listEntry(row)) console.log(line);
    const count = (n, one, many) => `${n ?? "?"} ${n === 1 ? one : many}`;
    console.log(rows.length === 0 ? "No TestFlight feedback." : `Showing ${rows.length}. In App Store Connect: ` +
      `${count(screenshots.total, "screenshot submission", "screenshot submissions")}, ${count(crashes.total, "crash report", "crash reports")}.`);
    const both = screenshots.complete && crashes.complete ? [...screenshots.rows, ...crashes.rows] : undefined;
    return pruneGone(left, both);
  }

  const { row, everything } = await lookUp(args.id);
  await pruneGone(left, everything);
  if (!row) throw new Stop("No TestFlight submission with that ID for this app.");
  if (args.command === "show") console.log(showDetails(row));
  else if (args.command === "screenshot") await downloadScreenshots(row);
  else await crashLog(row, args.print);
}

try {
  await main();
} catch (error) {
  console.error(error instanceof Stop ? error.message : `Failed: ${error.message}`);
  process.exitCode = error instanceof Stop ? error.code : 1;
}
