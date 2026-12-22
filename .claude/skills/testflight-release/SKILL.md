---
name: testflight-release
description: Build and upload a TestFlight release of Stacked — when the user says to release, ship or upload a build — from their choices through the reviewed release branch, the archive, the upload, their App Store Connect steps and the after-upload check.
---

# TestFlight release

Every upload, in order. Whether to release, the version, What's New and the What to Test note are the user's
decisions (AGENTS.md); everything else here is yours. The last release record —
the highest-numbered `work-record/release/<version>-build-<build>.md` — is the template and says which commit the
last build came from.

## 1. The user's choices

Ask in one go: the **version and build** (build = the last + 1; the version stays unless they say otherwise), whether
the build gets an in-app **What's New** (D62: a big new feature or change gets one, small fixes and features the note
only — offer your call, and ask when unsure), and the **What to Test** note. Draft the note from the tickets since the
last build: plain words ("Build N adds…", "Fixed…"), then what to try, ending "Send anything odd from Profile → Send
Feedback." The user may edit it.

Done when: the user has answered all three.

## 2. Ready check

- Every ticket since the last build is merged into `main` with a clear verdict from its independent reviewer (T6).
- **Contents:** `git diff --stat <last build's commit>..origin/main -- WorkoutTracker WorkoutTrackerWidget
  WorkoutTrackerWatch Config server` — every app change belongs to a listed ticket.
- **Stored format, for the release:** did `StoreFormatGuardTests.approvedFingerprint` change since the last build, or
  anything that rewrites stored rows or preferences on first launch? The record says so (testers get N1's safety copy).
- **Gate S, for the user's phone:** compare against the build **installed on the phone** (STATE's phone facts), not the
  last upload — a phone that skipped a build crosses that build's format change too. Any fingerprint change or
  first-launch rewrite between the installed build's commit and this one → **Gate S** before the phone installs it
  (DEVELOPMENT → *Container backup and restore*). An installed build that STATE does not establish → ask the user, and
  until then Gate S stands. Otherwise "no Gate S" and why.
- **Server:** a change under `server/` is deployed before the upload (`server/README.md`); otherwise "no server change".

Done when: contents, stored format, Gate S and server each have an answer backed by the diff (and, for Gate S, the
installed build).

## 3. Branch and numbers

Branch `ericlee4992/release-<version>-<build>` off `origin/main`. Raise `CURRENT_PROJECT_VERSION` at **every**
occurrence in `WorkoutTracker.xcodeproj/project.pbxproj` (and `MARKETING_VERSION` when the version changes).
`grep -E "CURRENT_PROJECT_VERSION|MARKETING_VERSION" WorkoutTracker.xcodeproj/project.pbxproj | sort | uniq -c` shows
one value of each across all targets.

With a What's New: append a `WhatsNewEntry` to `WhatsNew.entries` (`WorkoutTracker/Domain/WhatsNew.swift`) with
**this build's number** and the user's approved title and lines. It shows once to people updating to this build or
later — not on a fresh install, not over a workout in progress — and stays in Profile → Help → What's New.

Done when: the uniq count shows a single build and version.

## 4. Verify

`scripts/prepare-test-simulator.sh`, then the Unit plan (`-testPlan Unit`); with a What's New also
`FloodlightWhatsNewUITests` (`-uiTestWhatsNew`) and its captures.

Done when: exit 0 with counts from the xcresult.

## 5. Release record

`work-record/release/<version>-build-<build>.md`, in the last record's shape: the user's choices, Contents (each ticket
linked), the Gate S and server statements, What's New, the What to Test note **verbatim**, the Evidence block, and a
*Build and upload* section to fill in. Commit and push the branch.

Done when: the record is pushed.

## 6. Release review

One round of the `review-round` skill on the release branch. The brief asks the reviewer to check: the build number in
every target and setting, app and widget agreeing; the record against the diff since the last build; the Gate S and
server statements; a note that says nothing the code doesn't do; nothing else in the build that rewrites the store.
The reviewer builds and runs the Unit plan.

Done when: `Verdict: clear`, written into the record's *Build and upload*.

## 7. Merge

`main` is checked out in the home checkout (`~/orca/projects/Health App`), so fast-forward it there: `git fetch`,
`git merge --ff-only origin/<release branch>`, `git push origin main`.

Done when: `git ls-remote origin refs/heads/main` prints the release branch's tip.

## 8. Archive

In the detached archive checkout `~/orca/workspaces/Health App/release-build` (clean, with `Config/Local.xcconfig`):
`git checkout --detach origin/main`, then `scripts/testflight.sh archive` (output under
`/tmp/stacked-release-<version>-<build>/`). It refuses a dirty checkout or targets that disagree, and checks the
archive: the widget embedded as `<app id>.widget`; app and widget version and build; `WTServerURL` exactly the
production server in `Config/Shared.xcconfig`; `WTGoogleClientID` present; signed by the team in `Local.xcconfig`.
`scripts/testflight.sh check <archive>` reruns the checks.

Done when: the script prints `ARCHIVE OK` and the archive path.

## 9. Upload

In the same checkout, as its own foreground command with its output on screen: `scripts/testflight.sh upload <the
.xcarchive>`. A successful upload makes the project's hook (`.claude/settings.json` →
`scripts/hooks/after-testflight-upload.sh`) add steps 10–11 to your context; it sees only a foreground run that exits 0
with the script's own output, and a session started before the hook existed or outside the repository (a Buzz agent)
gets nothing — steps 10–11 apply all the same. The script signs in with the App Store Connect API key when one is set
up (`scripts/testflight.sh auth` says which; DEVELOPMENT → TestFlight build checklist). **Exit 2** means the Xcode
account is used and is not signed in: the user signs in at Xcode → Settings → Accounts (an agent cannot enter the
password or code), then rerun the upload on the same archive. **Exit 3** means App Store Connect refused the API key
(its role or a revoked key): the user fixes the key, or removes `uploadKeyId` to use the Xcode account.

Done when: `UPLOAD OK`, with the time.

## 10. Record and hand over

Back in the release worktree, on the release branch (`git branch --show-current`; the archive checkout stays
detached at the shipped commit): add the archive and upload lines and the user's next steps to the record; rewrite
STATE's top (the *Updated* line and
the first RESUME HERE bullet: the build, the time, Gate S or not). Commit and push the release branch, fast-forward
`main` from the home checkout as in step 7, then
watch GitHub Tests on `main` (`gh run list --workflow tests.yml --branch main`).

Tell the user, in plain words:

1. Apple processes the build in 10–30 min.
2. **Developer** (internal) → Builds → + → the build → Add (no review). With Gate S, the backup comes **before** the
   install: keep the build out of Developer, or turn off Automatic Updates for Stacked in TestFlight, until it is done.
3. **Friends** (external) → Builds → + → the build → Next → paste the What to Test note → Submit for Review.

Neither group adds new builds automatically. You may select and fill in App Store Connect; the user clicks Add and
Submit.

Done when: the record, STATE and `main` show the upload, and the user has their steps.

## 11. After-upload check

Two checks that the published records agree with Git, the checkouts and CI — every release, hook or no hook:

1. **Sync check:** from the release worktree, `scripts/release-sync-check.sh <version> <build>`. It reads the record
   and STATE from `origin/main` and checks the checkouts, the archive and the GitHub runs; fix every `FAIL`, push,
   fast-forward `main`, rerun. A `WARN` for a run still going: look again before handing over.
2. **Fable cross-check:** a Fable 5.2 agent reads the records as a fresh session and reports mismatches; you fix and
   it re-checks — [release-cross-check](../../../docs/agents/release-cross-check.md) has the agent settings, the
   rounds and the brief.

Done when: the sync check prints `SYNC CHECK: clean` on the final `main`, the Fable report's last line is
`Verdict: clear`, that verdict is in the release record, and the user has been told.
