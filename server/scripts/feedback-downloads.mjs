// Downloaded feedback copies (screenshots, crash logs) in server/.feedback: the one clean-up policy that feedback.mjs
// (in-app feedback) and testflight-feedback.mjs (TestFlight feedback) share (tester-feedback 03). The privacy policy
// promises copies are gone within 30 days (public beta ticket 08); every run of either script deletes copies 15 days old
// or more, so with a run at least every 15 days no copy outlives 30. Each script then deletes its own copies whose
// feedback no longer exists, and only its own: a TestFlight copy is never in D1, and an in-app copy is never in App
// Store Connect, so checking the other script's files would delete them all.
import { readdirSync, rmSync, statSync } from "node:fs";
import path from "node:path";

/** Half the policy's 30 days, inclusive: with a run at least every 15 days, no copy outlives 30 (08e #1). */
export const DOWNLOAD_PRUNE_AGE_MS = 15 * 24 * 60 * 60 * 1000;

/** Every TestFlight download's name starts with this; in-app screenshot names are their R2 key's base name (a UUID). */
export const TESTFLIGHT_PREFIX = "testflight-";

export const isTestflightDownload = (name) => name.startsWith(TESTFLIGHT_PREFIX);

export function removeDownload(dir, name, why) {
  rmSync(path.join(dir, name), { force: true });
  console.error(`Deleted the downloaded copy ${name} (${why})`);
}

/**
 * Deletes every copy in `dir` 15 days old or more, whichever script saved it, and returns the names that are left
 * (none when the folder does not exist). Always runs first, whether or not the feedback source can be reached.
 */
export function pruneExpiredDownloads(dir, now = Date.now()) {
  let files;
  try { files = readdirSync(dir); } catch { return []; }
  const cutoff = now - DOWNLOAD_PRUNE_AGE_MS;
  const kept = [];
  for (const name of files) {
    if (statSync(path.join(dir, name)).mtimeMs <= cutoff) removeDownload(dir, name, "15 days"); else kept.push(name);
  }
  return kept;
}
