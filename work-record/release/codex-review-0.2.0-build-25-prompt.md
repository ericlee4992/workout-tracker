# Codex release review — Stacked 0.2.0 (25)

You are the independent reviewer (T6) of a TestFlight release. Repository:
`/Users/ericlee06/orca/workspaces/Health App/release-0.2.0-25`, branch `ericlee4992/release-0.2.0-25`, off `main` `b6a2d6f3`. Diff ranges:
`8889ed13..HEAD` (everything since the last build, 0.2.0 (24)) and `b6a2d6f3..HEAD` (this release branch alone). Claude prepared the release.

Read first: `AGENTS.md`; the release record `work-record/release/0.2.0-build-25.md`; the tickets it links (gym logging 01–03, weight precision 01) and
the final Codex reports on them (linked in the record); D104–D108 in `docs/DECISIONS.md`; `docs/DEVELOPMENT.md` → "When a backup is required" (Gate S);
`docs/STATE.md`.

Check:
1. **The build number:** `CURRENT_PROJECT_VERSION` 25 and `MARKETING_VERSION` 0.2.0 in every target and setting
   (`WorkoutTracker.xcodeproj/project.pbxproj`), app and widget agreeing in a built product's Info.plist.
2. **The record against the diff:** `git diff 8889ed13..HEAD -- WorkoutTracker WorkoutTrackerWidget WorkoutTrackerWatch Config server` — every app and
   server change belongs to a listed ticket that ended with a clear verdict, or is the one comment the record names. The release branch itself changes
   only the build number and records (README, STATE, the record, this brief). Anything else in the repository since build 24 that the record leaves out.
3. **Stored format:** `3ce4f926…` → `9ff1c53b…` is exactly three added optional fields on `SetRecord` (`weightSource`, `repsSource`, `weightEntry`);
   a build 24 store opens with every logged set as it was.
4. **First launch and later rewrites:** look for anything since `8889ed13` that rewrites stored rows or preferences on first launch. The record says there is
   none, and that one rewrite happens later: `PlateLoading.settle` (`WorkoutTracker/Domain/WeightEntry.swift`; callers in `LiveSetRow`,
   `WorkoutActivityCommands`, `WorkoutSession`) empties older suggestions in the open sets of a workout left unfinished across the update, never a logged set or a number the
   user typed. Is that statement right and complete? In particular: can a build 24 draft whose numbers the user typed be taken for a suggestion and emptied?
   A logged set or a typed number that changes by itself is a P1.
5. **Gate S and testers:** the phone has build 24 (`3ce4f926…`), so Gate S is needed; the user's recorded decision is to skip the backup. Friends do not get
   this build. Check that the record and STATE state both correctly; the decisions themselves are the user's.
6. **What a scan sends, now that recognition is on for the first time:** `MachineRecognition.Request` / `ScanMatching` / `server/src/ai.ts` against the privacy words in
   `server/src/pages.ts` (each machine's name, model, category and exercises; not the gym's name, the machines' photos or history). Anything sent beyond those words, or
   a list sent from a path the words do not cover, is a P1.
7. **Server:** `git diff a895aae1..HEAD -- server` is empty, so the deployed `2d6b03af` is what the record says. No server test run is needed (nothing changed
   since your gym logging 01 review; `node_modules` is not installed here).
8. **The What to Test note** (verbatim in the record) must say nothing the build doesn't do.
9. **[Refused saves 01](../refused-saves/issues/01-a-refused-save-changes-nothing.md)** is known and open; the user chose to release with it, for their own phone. Do not re-raise it;
   report only something new or worse than that ticket says.

Run (by AGENTS.md's "What the reviewer reruns"; no UI tests — only the build number and records changed on this branch): build and the Unit plan on
WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-rel25-codex`. The author runs nothing meanwhile. Leave WT-Floodlight and
WT-iPhone27 alone. Author's evidence: `/tmp/wt-rel25-unit.xcresult` (counts in the record).

Rules: modify nothing but the report; no phone, Apple account, archive, upload, deploy, push or desktop control.

Write `work-record/release/codex-review-0.2.0-build-25.md`: numbered findings (P0–P3, file:line, scenario, fix), what you ran with counts and exit codes, and the
last line exactly `Verdict: clear` or `Verdict: not clear`.
