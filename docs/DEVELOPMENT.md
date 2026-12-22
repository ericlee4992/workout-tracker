# Development and troubleshooting

Read this for build, test, simulator, device-install, or environment work. Current installed
commit, expiry, and backup facts are in [STATE](STATE.md). Historical incidents and their
original evidence are preserved in the [archive](archive/README.md).

## Commit hook

`git config core.hooksPath scripts/git-hooks`, once per clone; it covers every worktree. (It was written in October 2026 but
found switched off on the main Mac on 2026-12-20; check with `git config core.hooksPath`.) On each commit, and each merge
that makes one (a fast-forward does not), it runs:

- `scripts/check-secrets.sh --staged` — **blocks** the commit when a staged file holds a key (server/README).
- `scripts/check-state-size.sh` — **warns** when the staged STATE is over 120 lines or 12,000 bytes; the commit goes ahead.
  Test: `scripts/test-check-state-size.sh`, also in the Server workflow.

## Verification scope

User-approved 2026-09-20 (T8): choose verification by the changed behavior and its callers.
For new work, this policy supersedes older blanket full-suite gates; past test evidence remains
historical. The implementer selects the smallest set that covers the change and directly affected
flows, records the rationale and named tests in the ticket, and runs them before merge. The
independent reviewer checks whether that scope covers the impact. Routine scope selection does
not need separate user approval.

| Change | Default checks |
|---|---|
| Text, icons, spacing or layout within one screen | Successful build, affected UI flows, real default/AccessibilityL captures of the changed screen |
| Logic, calculations or unit conversions | Relevant unit/integration tests; affected UI flows where the behavior is exposed |
| New feature | Feature tests plus adjacent integration flows and relevant domain tests; captures for changed screens |
| Shared navigation, workout lifecycle, persistence or broad refactoring | Trace affected callers and run broader relevant suites; escalate to full UI when targeted coverage cannot bound the regression risk |
| Documentation, agent rules or skill instructions only | Links, consistency and archive preservation; no app build or app tests |

### Tiers and test plans

Testing-workflow ticket 01 (2026-11-08). The scope is chosen by tier; a scope is named by a **test plan** in
`TestPlans/`, so Claude and Codex run the same sets (`xcodebuild test -testPlan <Name> …`, `-only-testing` narrows
within it). Plans: **Unit** (the unit target), **TodayTrain**, **Workout**, **HistoryProgress**, **GymsExercises**,
**ProfileAI**, **Review** (the older per-screen design-review suites) and **Full** (the default: both targets,
everything). Every UI class sits in exactly one area plan, each area plan includes the launch-only
`AAAWarmUpUITests` (it sorts first, so a serial run starts with it; a parallel run gives it to one clone only, so it
does not warm the others), and `python3 scripts/test-plans.py --check` fails when a class is unmapped or a plan is stale
— add a new UI class to `AREAS` in that script and run it without `--check`.

| Tier | Checks |
|---|---|
| Every code edit | `xcodebuild build` (or `build-for-testing`) succeeds |
| Small change | The affected unit suites (`-only-testing`) + one affected UI class + `scripts/explore.sh` screenshots for a visual change |
| Ticket done | The ticket's area plan(s), or the Unit plan + named UI classes when the change is narrower; captures of the changed screens only (light/dark × default/AccessibilityL) |
| Checkpoint (after N5) and release (R) | Full, with every capture — ask the user first (over ~20 min) |

The Unit plan takes ~100 s on a booted simulator; run it whole rather than picking suites when a Domain change has
several callers. Never remove coverage, weaken an assertion or claim untested behaviour works.

**Quick exploration** (no test written): `scripts/explore.sh -s light,dark,light-axl -n <name>` installs the newest
Debug build, grants motion and location so no permission alert covers the screen, launches with the design sample
(`-f empty` for an empty store, `-- <args>` for more launch arguments) and saves one PNG per look. Use it for a new or
changed screen and "does this look right"; write a capture test only for a screen worth guarding.

**Reporting:** each ticket's evidence ends with this block (counts and exit codes from the xcresult, not a summary):

```
Verified: <plan or named tests> — <passed>/<total>, exit <code>, <xcresult path>
Not verified: <what and why — e.g. device-only, untested hardware>
Known flaky: <test — symptom — follow-up ticket>, or "none seen"
```

### When to run the full UI suite

Run it for a major release candidate, broad/uncertain changes whose impact spans core flows and
cannot be covered confidently by targeted checks, or an explicit user request. Also use it for
planned periodic regression checks at stable checkpoints. A routine edit, a new source file,
starting another task, merging, or installing on the personal phone is not itself a trigger.
Record the release, risk or periodic-check reason when selecting a full run; no recurring job
is implied by this policy.

After a failure, reproduce with the focused case and test the fix there first. Re-run affected
checks after subsequent changes; broaden or repeat suites when new failures, wider impact or
unresolved concerns justify it. A docs/evidence-only commit can reuse unchanged tested code's
results. Once the selected checks and independent review are clear, proceed to merge/delivery.

A passing scope means actual successful exits and result summaries, with skipped tests and
untested hardware behavior stated honestly. Successful builds for code changes, independent
review (T6), migration/data-preservation tests where applicable, and DEVELOPMENT's backup,
signing, fresh-binary and launch checks for installation remain required.

## Build and test

Check `xcodebuild -version` when beginning environment work. Simulator builds need no local
signing setup. Device builds use the gitignored `Config/Local.xcconfig`, copied from
`Config/Local.xcconfig.example` with the developer's own team ID and bundle-ID prefix.

```sh
xcodebuild -project WorkoutTracker.xcodeproj -scheme WorkoutTracker \
  -sdk iphonesimulator -configuration Debug build

xcodebuild test -project WorkoutTracker.xcodeproj -scheme WorkoutTracker \
  -sdk iphonesimulator -destination 'platform=iOS Simulator,name=WT-iPhone27' \
  -only-testing:WorkoutTrackerTests

xcodebuild test -project WorkoutTracker.xcodeproj -scheme WorkoutTracker \
  -sdk iphonesimulator -destination 'platform=iOS Simulator,name=WT-iPhone27' \
  -only-testing:WorkoutTrackerUITests
```

**Before a session's first run:** `scripts/prepare-test-simulator.sh [udid]` (default WT-Floodlight; give it the ID of the
simulator the test command names — STATE lists them). It boots the
simulator and leaves it booted — when xcodebuild boots one itself it shuts it down after the run, so every later run
pays ~35 s again (measured: a 3-test run 8 s booted, 41–49 s otherwise) — and turns off iOS's keyboard minimisation so
parallel clones show the software keyboard. Then `build-for-testing` after **any** edit to app or test source, and
rerun with `test-without-building` only while the source is unchanged — another test selection, plan or launch
argument. `test-without-building` runs the bundle last built, so an edited test would not run (codex-review-01 #2). A
no-change `xcodebuild test` still spends ~13 s on the build.

For targeted checks, narrow `-only-testing` to `WorkoutTrackerTests/<Suite>` or
`WorkoutTrackerUITests/<Class>/<testMethod>`, using names from the actual tests. The commands
above show whole-target runs for when that scope is selected. The shared scheme includes both
targets; omitting `-only-testing` runs both and should be deliberate. Source and test
files auto-register through Xcode's synchronized folders. If `WT-iPhone27` is absent, inspect
`xcrun simctl list devices available` and available device types/runtimes; create an available
iPhone (for example `xcrun simctl create WT-iPhone27 'iPhone 17 Pro'`) or use an existing one.
Screenshot launch environment `PROTO_SCREEN=gyms|exercises` selects the corresponding tab.

The full UI suite took about 51 minutes for 85 tests on 2026-09-20; there were 514 UI test functions on 2026-12-21, so
expect far longer (T8) and ask the user first. Launch long tests detached
so a tool timeout does not kill them. Write a script with the complete command, redirect its
output, and append the actual exit code to a status file. Launch it via Python
`subprocess.Popen([script_path], start_new_session=True, stdin=subprocess.DEVNULL,
stdout=log_handle, stderr=subprocess.STDOUT)`; macOS has no `setsid` executable. Use a unique
`-resultBundlePath` for each run. Poll with short foreground waits. Preserve the script, PID,
tested commit, log, and result path in the ticket if handing off mid-run.

Read `** TEST SUCCEEDED **`, the actual exit status, and the summary from
`xcrun xcresulttool get test-results summary --path <result.xcresult>`. A piped `grep` exit 0
does not establish that `xcodebuild` succeeded. A missing shell continuation once turned a
focused run into the entire suite. Avoid broad `pkill` patterns that can kill another run.

**Parallel UI runs (the user's choice, 2026-10-13; two workers since 2026-11-09):** a UI selection of more than a few
classes runs on simulator clones — add `-parallel-testing-enabled YES -parallel-testing-worker-count 2` to the
`xcodebuild test` command with the usual single `-destination`. Xcode clones that simulator per worker ("Clone 1 of
WT-Floodlight") and deletes the clones afterwards; classes are spread across them, each clone with its own app data
and defaults, so a class must not depend on another class having run first. **Two workers, and never two heavy runs
at once** (the user, 2026-11-09, after near-full CPU and thermal throttling): three workers plus a reviewer's
concurrent build/test run saturated this Mac (16 GB, 10 cores) and slowed or flaked both. The author does not start a
build or test run while the reviewer's is going (and briefs the reviewer the same way); wait for its report. Unit tests stay serial (they are fast, and parallel unit runs in one
process would race shared stubs). If a failure appears only in a parallel run, rerun that class alone, serially,
before diagnosing it — load is the first suspect. Give every run its own log, status and result path (a stale earlier
run once overwrote a later run's `unit2.log`/`unit2.status` in ticket 03).

Run suites serially on a simulator otherwise. Two historical heart-rate tests used to flake under
load due to wall-clock staleness; cardio ticket 06 now injects fixed clocks in them and tests
expiry by advancing time. For new timing failures, rerun affected tests without competing work,
then the selected regression scope before treating them as product failures. Persistent timing
failures need a controlled clock, not a longer arbitrary timeout. A UI failure likewise needs its focused
rerun before diagnosis.

## Simulator and UI-test pitfalls

- **An Xcode update can remove every simulator runtime** (found 2026-12-20 after Xcode 27.3): `xcrun simctl list
  runtimes` is empty and each simulator says "unavailable, runtime profile not found". Builds still succeed, so check
  runtimes before planning a test run. `xcodebuild -downloadPlatform iOS` installs the current one (9 GB for 27.3: ask
  first), then `xcrun simctl upgrade <udid> <runtime id>` moves an existing simulator to it and keeps its ID, so nothing
  that names the WT-… simulators changes (done 2026-12-20).
- Match the simulator runtime to the phone OS in STATE when investigating device-only UI bugs.
  `xcodebuild -showsdks` reports SDKs, not installed runtimes; use `xcrun simctl list runtimes`.
  AI ticket 07's blank template row reproduced on iOS 27 but passed on iOS 26.5. The added
  `WT-iPhone27` simulator provides that regression gate. Only the iOS 27.3 runtime is installed now
  (2026-12-21), so nothing older is checked here. Do not infer phone behavior from an older runtime's green result.
- If a completed test suite stalls while Xcode collects optional `simctl diagnose` output,
  inspect that exact child process separately from xcodebuild. Ticket 07 retained all test
  evidence, stopped only the identified diagnostic child, and used
  `-collect-test-diagnostics never` for subsequent runs. Actual xcodebuild exits and completed
  xcresult summaries remain required; a suite-passed line alone is not a finished run.
- An Xcode update can leave an old CoreSimulator service running. After confirming the stale
  service error, restart that service (2026-09-17: `pkill -9 -f CoreSimulatorService` fixed it).
  Coordinate with other runs before restarting services. Repeated simulator install failures
  after fixing the build may require erasing the dedicated test simulator, which deletes its data.
- **Poll with an early exit, never `for _ in 0..<N where !cond { … }`.** A `for … where` loop evaluates `cond` on
  all N iterations even after it holds (the `where` only skips the body), and each XCUITest query costs 0.1–1 s, so a
  10-step visibility poll spent ~11 s on an element already on screen. Write
  `for _ in 0..<N { guard !cond else { break }; … }` and keep the assertion after the loop. Ticket 01 rewrote all 85
  such loops: `CardioUITests` went from 617 s to 362 s.
- **A UI test that times out right after a tap with "App event loop idle notification not received" is an app hang,
  not a slow test:** XCTest attaches a spindump to that step (`xcrun xcresulttool export attachments --path <xcresult>
  --output-path <dir> --test-id '<Class>/<test>()'`); read the app's main thread before touching timeouts. The
  intermittent cardio start was the main thread blocked in a synchronous notification-center call (ticket 01).
- UI tests launch with `-uiTestReset` into a disposable store. Without `-uiTestHeartRate`, they
  use `DisabledHeartRateProvider`, preventing HealthKit permission sheets from obscuring tests.
  Fixture flags must also be guarded by `WorkoutTrackerStore.fixtureIsEnabled`.
- SwiftUI list buttons have not responded reliably to synthetic desktop clicks here; use
  XCUITest for interaction and captures. The simulator has no camera; use the scan fixture.
- Picker rows under a keyboard may ignore taps. Tap the row's text; dismiss the keyboard
  with Return and scroll until lazy List content exists. A partly obscured control can be
  `isHittable`: assert its frame above the tab bar or pinned rest bar as appropriate.
- An alert text-field tap positions the cursor where it lands; tap near its trailing edge
  when appending. A Label's identifier in a List can land on the cell. A screen-level
  identifier can replace a safe-area button's identifier.
- A sheet attached directly to a List Section once silently never presented; attach it to a
  row or a stable ancestor. A pushed screen needs its own presentation flow; a dialog attached
  only to the covered Start List may not appear. A deletion `confirmationDialog` once showed
  no Cancel; the shared machine-deletion component uses an alert with both actions.
- `safeAreaInset` already reserves scroll space. A pinned control may still need a
  background-to-clear fade for rows passing underneath it.
- A quantitative-x `BarMark` once drew no bars; captures caught it. `chartXSelection` inside
  a List lost to scrolling; the shipped chart uses an explicit overlay gesture instead.
- A `Menu` label inherits accent tint unless set explicitly. Match `@ScaledMetric` text
  styles to base sizes so icons do not outgrow their tiles at accessibility sizes.
- Canvas artboards have rendered blank from local HTTP even for known-good files. Use a
  plain board HTML for local captures; inline mask assets as data URIs when `file://` blocks
  them. The committed screenshots are the review evidence.
- **Keyboard behaviour (ticket 13, 2026-10-17):** test on an iOS 27 simulator (WT-iPhone27
  `47D21838-69A6-4BCB-AE90-B0D9C0AAA70B`) with the **software keyboard**: `defaults write com.apple.iphonesimulator
  ConnectHardwareKeyboard -bool false` and shut the simulator down first; delete the key afterwards (it is normally
  unset). With a hardware keyboard the simulator shows a keyboard-toolbar Done that the phone did not. App screenshots
  omit the keyboard window: use `XCUIScreen.main.screenshot()`. Even then the iOS 27 simulator's keyboard rendering
  and accessibility frames disagree (keyboard missing from frames, a focused field drawn behind the number pad while
  its frame is above it, keyboard `minY` reported below the screen after typing); the keyboard's frame starts below
  its ~44 pt suggestion strip. Read keyboard frames once settled, and confirm visual keyboard questions on the phone.

## Simulator screen control

`scripts/sim-ui.sh` lets an agent look at and drive the simulator's screen — tap through a prototype, check a flow by
hand, read what a screen shows — without a UI test (agent-skills 03, trial passed 2026-11-18). It wraps the CLI of
[MobileBuildMCP](https://github.com/getsentry/MobileBuildMCP) (formerly XcodeBuildMCP), **pinned at 2.7.1** in the
user-local Node (`npm install -g mobilebuildmcp@2.7.1`; the script refuses another version). Its Sentry telemetry is
off: `.mobilebuildmcp/config.yaml` says `sentryDisabled: true`, which the tool reads from its **working directory**
(no parent search) before it starts Sentry — so it covers the script's calls (run from the repository root) and the
repository's daemon (started there), but not a bare `mobilebuildmcp` run from a subdirectory: always go through the
script, which also exports `MOBILEBUILDMCP_SENTRY_DISABLED=true` and refuses to run without the file. The script clears
the tool's other environment variables and refuses `--socket` and `--daemon-log-path`, so calls reach this repository's
daemon; that daemon serves a call only when its own registry entry names this root, the pinned version and a start
after the config file last changed — otherwise the script stops it (and stops itself if the daemon's status can't be
read) and the call starts a fresh one.
Builds, tests and installs stay this file's `xcodebuild` and `simctl` procedures; its `init`, MCP server and physical-
device tools are not used.

The loop: install and launch the app as usual (with the launch arguments you need), then
`scripts/sim-ui.sh ui-automation snapshot-ui --simulator-id <udid>` → targets as `ref|action|role|label|value|id`
(our accessibility identifiers appear in `id`) → `tap`, `type-text --replace-existing`, `swipe --within-element-ref
<scroll ref> --direction up` with a ref from the **latest** snapshot → snapshot again after any navigation, sheet or
scroll. `ui-automation screenshot --return-format path` saves a small JPEG under `$TMPDIR` to read; move one worth keeping
into the ticket's captures and delete the rest. `scripts/sim-ui.sh <workflow>
<tool> --help` lists the rest.

- Typing takes US-keyboard characters only: no "·", accents or Korean (`ACTION_FAILED`) — type those in a UI test.
- Each action is slow, about 10–13 s (a snapshot ~4–13 s): the five-step My settings flow (removed since, D97) took ~160 s.
- Each action is a little slower through the script's daemon check (the flow: ~187 s).
- Its daemon keeps running between calls (element refs live there); `scripts/sim-ui.sh daemon stop` ends it. Files:
  logs and state in `~/Library/Developer/MobileBuildMCP`; the socket in `$TMPDIR/mobilebuildmcp-<hash>/`; screenshots
  in `$TMPDIR`. Keep it idle while another agent's heavy run is going.
- Xcode 27's Device Hub simulators work (2.7.0+). No macOS permission prompt appeared in the trial; if one does, the
  user decides.
- To update: read the changelog since 2.7.1, install the new exact version, change `expected` in the script and this
  section.

## Real-device installation

The interactive `scripts/install-on-device.sh` is for first-time human setup. For an already
configured phone, use the direct path below. Reinstalling the same bundle ID preserves the
container; say so before installing. Confirm an appropriate export backup before a schema or
history migration. Run `LegacyStoreMigrationTests` for schema changes before touching the
phone. The fixtures are `WorkoutTrackerTests/Fixtures/*.store`; one must be in the format of the build installed on the phone
(STATE names both). `StoreFormatGuardTests` holds each format's fingerprint and says which test opens which fixture; if none
matches, make one from the installed build's commit first.

```sh
xcrun devicectl list devices
xcodebuild -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -configuration Debug \
  -destination 'generic/platform=iOS' -allowProvisioningUpdates \
  -derivedDataPath /tmp/wt-device-build build
# After checking the built product and profile below:
xcrun devicectl device install app --device <device-id> \
  /tmp/wt-device-build/Build/Products/Debug-iphoneos/WorkoutTracker.app
xcrun devicectl device process launch --device <device-id> <bundle-id>
```

Use a generic build destination: targeting a sleeping phone by ID once hung the build for
22 hours waiting for device preparation. Installation still needs the phone. A successful
install does not establish successful launch; a locked phone can refuse remote launch.
Record that distinction in STATE and ask the user to open it when necessary.

- **Transport:** a first disconnected Wi-Fi tunnel may wake on retry. If it remains
  `unavailable`, ask for USB after one retry. Ten minutes of Wi-Fi retries did not fix it.
- **Locked phone:** disk-image mount error 12040 with a connected tunnel can mean the phone
  needs its first unlock since boot (`devicectl device info lockState`). Developer Mode must
  also be enabled and confirmed after reboot; cached device status can be stale.
- **Stale binary:** a failed/timed-out build can leave an old app that installs successfully.
  A background build once returned success but left old assets. Check the product timestamp
  and a new-code symbol/string in `WorkoutTracker.debug.dylib`, or inspect new assets with
  `assetutil --info`. Debug Swift code is in the dylib, not the small launcher executable.
- **Signing account:** Xcode updates have signed the Apple ID out. An absent account makes
  profile minting fail even when a remembered team and old profiles are present. The user
  signs back in through Xcode Settings → Accounts; an agent cannot supply password/2FA.
- **Certificate chain:** missing WWDR G3 can report zero signing identities despite a valid
  development certificate. The setup script checks/repairs the intermediate certificate.

## TestFlight build checklist

The steps — the user's choices, the ready check (Gate S, server), the build number, the record, the release review,
the merge, `scripts/testflight.sh archive` and `upload`, the user's App Store Connect steps and the after-upload check —
are the [`testflight-release`](../.claude/skills/testflight-release/SKILL.md) skill. Builds 5 and 6 are worked examples
in tickets 08 and 13; each build's record is in `work-record/release/`.

**Signing in with an API key (agent-skills 08, 2026-12-05):** `scripts/testflight.sh archive` and `upload` sign in to
App Store Connect with an API key when `~/.appstoreconnect/stacked.json` has `uploadKeyId` (beside the team's
`issuerId`, which the feedback script's key shares) and the key is at
`~/.appstoreconnect/private_keys/AuthKey_<uploadKeyId>.p8`, mode 600. The key has the **Admin** role: builds are signed
in Apple's cloud, and the feedback script's narrower key was refused ("Cloud signing permission error"). Unlike the
Xcode account's session, which Apple ended twice in 14 hours (builds 22–23), a key lasts until it is revoked.
`scripts/testflight.sh auth` says which sign-in will be used. Without `uploadKeyId` the Xcode account signs in as
before (exit 2 when its session has ended); only a missing config or a config with no `uploadKeyId` at all means the
account. A set-up key that App Store Connect refuses exits 3 — never a silent fallback to the account; a wrong set-up
(an `uploadKeyId` that is not a 10-character string, a missing or malformed `issuerId`, a key ID without its file, a
symbolic link, a file others can read, bad JSON, a config link to nothing) stops with exit 1, and so does a key file
Xcode cannot read ("Invalid authentication key credential"). A log that cannot be opened stops the script before Xcode starts;
one that fails while Xcode runs (a full disk, a cut final line) is reported as an unknown result — check App Store
Connect before running it again. A config the script may not look up (a folder without permission) stops too. The key file and IDs stay on this Mac, outside the
repository; the logs the script keeps (`archive.log`, `upload.log`) and everything it prints show the key ID's last four
characters only and never the issuer (Xcode echoes both in its command line; the script masks them). Test: `scripts/test-testflight-auth.sh` (a stub `xcodebuild`; nothing reaches Apple). A new key: App
Store Connect → Users and Access → Integrations → App Store Connect API → Team Keys → + (Admin) → download it once →
move it into `~/.appstoreconnect/private_keys/` → set `uploadKeyId`.

The after-upload check (step 11; agent-skills 06):
- **Hook:** `.claude/settings.json` registers `scripts/hooks/after-testflight-upload.sh` as a `PostToolUse` hook on
  Bash. After a foreground `scripts/testflight.sh upload <archive>` run as its own command (optionally after `cd <dir>
  &&`; quoted paths are fine; read with Python's `shlex`, never evaluated) whose output is that upload's own — "Uploading <that archive>", last line `UPLOAD OK:` —
  it adds steps 10–11, naming the build, to the session's context. A conditional reminder that asserts no success
  goes instead to an upload run in the background, and to a compound command that printed `UPLOAD OK` (an old log
  beside a new upload, `upload … | tee`); everything else, including redirected output, gets nothing. Claude Code
  sends a failing command to `PostToolUseFailure` (not registered) and gives `PostToolUse` no exit code — hence the
  output checks. A session loads the hook at start: one opened before the file existed, or a Buzz agent (it runs in
  `~/.buzz`), does not have it. Test: `scripts/hooks/test-after-testflight-upload.sh` (recorded payloads
  in `scripts/hooks/fixtures/`).
- **Sync check:** `scripts/release-sync-check.sh <version> <build>` — read-only; records from `origin/main`, the home
  and archive checkouts, the release branch and worktree, the archive, the GitHub Tests and Server runs, relative
  links. Exit 1 on any `FAIL` — a check that could not run counts (a failing `git status`, a stale worktree entry, a
  CI run whose commit is not local). Test: `scripts/test-release-sync-check.sh`.
- **Fable cross-check:** [release-cross-check](agents/release-cross-check.md).

## Provisioning expiry

TestFlight builds do not use these profiles: the project has been on a paid team since 2026-10-13, and the phone runs
TestFlight. What follows is from the free account, whose app and widget had separate seven-day profiles; it still
explains a development-signed install that stops opening. A rebuild may
reuse an almost-expired profile; reinstalling an existing binary never extends its expiry.
The on-phone symptom has been "this app is no longer available" while the app remains listed
as installed. Remote launch can reveal the signing error.

Profiles on this Mac live under `~/Library/Developer/Xcode/UserData/Provisioning Profiles/`.
Read expiry with `security cms -D -i <profile.mobileprovision> | plutil -extract ExpirationDate raw -`.
Check the built app's `embedded.mobileprovision` and its widget's profile before installing.
For a fresh week before expiry, first ensure Xcode has a signed-in account, back up the two
matching profiles, move them aside, then rebuild with `-allowProvisioningUpdates`. Restore
the backups if minting fails. Verify both new expiration dates; renewing only an expired
profile lets app/widget clocks drift, and the widget can die while the app still launches.

After every profile had expired (2026-09-24 → renewal 09-29), Xcode had emptied the profile
folder and the phone had dropped its trust of the developer app: a fresh, correctly signed
build installed but remote launch failed with "…its profile has not been explicitly trusted by
the user" (FBSOpenApplicationErrorDomain 3). The user re-trusts it on the phone (Settings →
General → VPN & Device Management → Developer App → Trust; needs internet). Back up before the
install as usual; the store is not opened until a launch succeeds.

## Container backup and restore

`scripts/container-tools/` checks copied app data containers (public beta ticket 01). The scripts open databases
only on temporary copies: opening a store in place can checkpoint its WAL and change the backup.

- `verify_container.py <dir> --out r.json` — SHA-256 manifest, `integrity_check` for every database, store counts
  (workouts, unfinished, sets, templates, every entity table); exit 1 on any failure. `--expect <earlier report>`
  requires the **restore set** to match byte for byte. `--export <export.json>` requires every workout and set ID
  of a JSON export taken just before the capture to be in the captured store, with equal counts (IDs and counts
  only; no values).
- `simulator_export.sh <capture> <out.json> <sim> <derived-data>` — restores a capture into a disposable
  Simulator named `WT-Backup*` (it refuses any other) from a `build-for-testing` with the real bundle ID, and runs
  `BackupExportUITests` (skipped unless `WT_BACKUP_EXPORT=1`) so the app exports it as JSON.
  `compare_exports.py <phone export> <round-trip export>` then requires the two exports to be equal (every value;
  `exportedAt` ignored, `appVersion`/`schemaVersion` must match). Timestamps that existed in export version 11 are compared
  as instants; newer ones (goals, body weights, machine links) are compared as text, so a different time zone on the
  simulator can fail the check with nothing wrong. This is the check that a capture holds the history the phone showed —
  but not the photos: an export says only that an entry or a machine has one (`compare_stores.py` covers them).
- `compare_stores.py <old dir> <new dir>` — every entity table row by row by `Z_PK` (`Z_OPT` ignored, `Z_ENT` by
  entity name, persistent-history `A*` tables skipped) and the preferences plist key by key; exit 1 if an old row
  is missing or changed, a table or column vanished, or a preference was removed or changed. Added rows, columns
  or keys pass but are listed for a person to judge. Same-schema restores only; not a migration comparator.
- `compare_trees.py <expected> <actual> [--within <path>]` — exact tree equality (paths and hashes), for the phone
  copy preflight. The restore-set filter does not cover `tmp/`; never use `--expect` for a probe.

**What integrity and comparison cannot prove.** A raw copy taken while the app writes can miss committed
transactions (an incomplete WAL): the capture still passes integrity, counts, `--expect` and a later
`compare_stores.py` against itself, and even `--export` when the lost transaction was an edit (Codex reviews 01
and 01b reproduced both). Hence the stable-copy rule below and the round trip (`simulator_export.sh` +
`compare_exports.py`), which caught exactly that case in the 2026-10-02 rehearsal (one set's reps differed
between the phone's export and a capture with its WAL cut off) while the same capture passed every other check.

**Restore set** — the user's data and settings: `Library/Application Support/` (the store and its `-wal`/`-shm`),
`Library/Preferences/<bundle-id>.plist` (`@AppStorage`: consents, appearance, last export, flags) and
`Documents/`. Caches, snapshots, saved state and HTTP storage are rebuilt by iOS. Outside the container
altogether: Keychain items (the sign-in session; team-scoped — the OpenAI key is gone since public beta 06), Health permissions (granted again) and the workouts the
app saved to Health (they stay in Health; check them by eye before and after).

**Stable backup (Gate S).** No workout in progress; a JSON export (Profile → Export & backup → JSON) **sent to the Mac**
by AirDrop or Files — the app deletes its own copy when the Export screen closes (`ExportView.swift:95`), so it is
never inside a capture; the app swiped away and absent from a **successful**
`devicectl device info processes` query (a failed query proves nothing); two captures; capture 2 passes `--expect`
capture 1's report; capture 1 passes `--export`; the round trip of capture 1 passes `compare_exports.py` against
the phone's export. The app stays closed until the step the backup protects is done. **Every raw capture after a
launch follows the same rule:** close the app, confirm it is gone with a successful process query, then copy.

**Restore into a new install** (a team change: iOS refuses to upgrade across application identifiers, so the old
app must be deleted). Rehearsed on the Simulator 2026-10-02 with a copy of the 09-29 backup — a direct restore and
the full cycle; every row of 15 tables and every preference kept; deleted rows, a changed consent, a changed
preferences byte and a capture missing a set all fail. Order: Gate S → the user approves and deletes the app →
install the new build and **do not launch it** (the store must not be created first) → copy the restore set in →
capture and `verify_container.py --expect <Gate S report>` → launch → close → capture → `compare_stores.py`.

On the phone. Copying **to** it (the restore) needs a development-signed build (`get-task-allow`). Copying **from** it is documented for those
too, but has also worked on a TestFlight build: see *TestFlight and App Store builds* below before relying on it.
```sh
xcrun devicectl device info processes --device <id> > /tmp/wt-processes.txt && echo "query ok"   # must say "query ok"; if not, stop
grep -i workouttracker /tmp/wt-processes.txt   # then this must print nothing (only the widget may be left)
xcrun devicectl device copy from --device <id> --domain-type appDataContainer \
  --domain-identifier com.ericlee4992.workouttracker --source / --destination <backup>/app-container
xcrun devicectl device copy to --device <id> --domain-type appDataContainer \
  --domain-identifier com.ericlee4992.workouttracker --source "<backup>/app-container/Library/Application Support" \
  --destination "Library/Application Support"   # likewise the Preferences plist and Documents
```
**Confirmed on the phone 2026-10-02 (Gate P, iOS 27.0, Xcode 27.0):** all three forms above work as written —
`copy from --source /` returns the whole container; `copy to` with a directory source places its *contents* at
`--destination` (no extra nesting); a file source lands at the exact destination path. Probe (a file, a nested
directory, a plist under `Application Support`/`Preferences` mirrors) round-tripped through `tmp/gateP/`;
`compare_trees.py` exit 0. Re-run Gate P after an Xcode or iOS major update. On the Simulator the same steps use `xcrun simctl get_app_container
<sim> <bundle-id> data` and `cp -Rp`.

**When a backup is required (the user, 2026-10-13: "yes skip the backup").** Gate S runs before an update only when
the update changes what the phone stores — a SwiftData model, schema or migration change (`@Model`, `@Attribute`,
`@Relationship`, `VersionedSchema`/`SchemaMigrationPlan`), a change to how existing rows or preferences are rewritten,
or anything else that touches the store on first launch. Every other update installs without one; check the diff
against the installed build's commit and record the finding in the ticket. Testers cannot back up, so their safety
comes from the app: migrations tested against a copy of real data, the developer installing each build first, iOS's
own backup, and the automatic in-app safety copy (**nutrition N1, built 2026-11-09**: before a build first opens a
store whose metadata no longer matches the model it copies the store's files to Application Support/`SafetyCopies`,
keeps the newest 2, and Profile → Export & backup → Safety copy restores one at the next launch; rehearse it on the Simulator with the
Debug-only `-safetyCopyRehearsal` launch argument and `compare_stores.py`). `StoreFormatGuardTests` pins the shipped format's fingerprint
(Core Data's entity version hashes plus indexes), every stored enum's raw values and samples of the JSON payloads kept in
`Data` attributes, and fails on a change, pointing to ticket 11. It cannot see code that rewrites existing rows on first
launch (repairs, backfills, seeding): those still need this review by hand.

**TestFlight and App Store builds were expected not to be copyable** (no `get-task-allow`), yet on 2026-10-13 a direct
`devicectl … copy from` of the installed TestFlight build 0.1.0 (1) on this phone (iOS 27.0) worked and matched Gate S
row for row (ticket 01 → Phase E). In-app JSON Export remains the routine backup.

Before a store-changing update (a schema change, a migration) on a phone running TestFlight, take Gate S's captures by that
**direct copy**, and check them as Gate S says: it worked once, so it must be proven again each time. If the copy and its checks
pass, install the update; the bridge is not needed.

**Only if the direct copy or its comparison fails: the backup bridge, which has never been tried** (ticket 01 skipped it). Turn off
TestFlight's Automatic Updates for the app; build a development build from **the exact commit of the installed TestFlight build**
(recorded per upload in the ticket and STATE) — never the new code, whose first launch could migrate or repair the store before the
backup; with the app closed, install it over the TestFlight build **without launching**; if installation demands a delete, stop; take
Gate S's captures with `--export`; if they do not pass, stop. Then install the new build.

## Plists and extensions

- Changing `INFOPLIST_FILE` requires a clean build and inspection of the resulting plists.
  An incremental success once omitted both HealthKit usage strings and would crash on access.
- `INFOPLIST_KEY_UIBackgroundModes` is silently dropped by generation; background modes live
  in `Config/WorkoutTracker-Info.plist`. Verify HealthKit usage strings and live-activity keys.
- The widget needs `NSExtension` in its partial plist plus version/build keys; missing them
  prevents installation of the entire app. `INFOPLIST_KEY_NSExtensionPointIdentifier` alone
  was silently ignored. Camera usage strings must also be present before presentation.

## Persistence and export lessons

- Capturing an enum in a SwiftData `#Predicate` caused a launch crash here, including an optional
  enum. Exercise the actual fetch/launch path when changing predicates; a successful build is insufficient.
- A one-shot version gate misses history arriving later. Data repair/migration gates need an
  idempotent per-launch check where later data must also be handled (D51); test repeat execution.
- Reusing an existing export column for a new meaning silently changes the backup format.
  Append fields and record the schema change rather than repurposing old columns.
- A test green in a full suite can depend on execution order. Run changed test classes in
  isolation as well when shared state or fetch order could affect their result.

## CI, tooling, and time-based behavior

- CI (`.github/workflows/tests.yml`) runs the Unit plan on GitHub's `xcode-27` image (a public preview; move to its GA
  label when there is one), selecting Xcode 27.2 when the image has it, else its newest 27 (this Mac has 27.3). Local tests are the pre-merge gate. History: `macos-15`
  could not build iOS 26; `macos-26`'s Xcode 26.6 failed to compile `LiveSetRow.swift`; on the virtual Mac
  `VNRecognizeTextRequest` never returns (the test host's stack sample showed it), which is why the unit run "hung" —
  the text-recognition tests were skipped there (`STACKED_CI=1`) until they were removed with the machine form's
  on-device label reader and the scanner corpus harness (D88, 2026-11-14); no test needs Vision now. Every test
  starts at once and main-actor tests queue on the slower runner, so the per-test allowance is 10 minutes (2 timed
  out 139 healthy tests). If a run is still going at 12 minutes the workflow samples the test host's stacks into the
  `xcodebuild-log` artifact — read that before guessing. First green run: 2026-11-14.
- Shell details: zsh does not word-split `$VAR`; use arrays for argument lists. Quote heredoc
  delimiters in review prompts so backticks and substitutions are not executed.
- For agent reviews, follow the active agent tooling file ([Orca](agents/tools-orca.md) now; [Buzz](agents/tools-buzz.md)
  for a task driven from Buzz). A report file's
  completion/content is stronger evidence than an idle or finished signal from the agent.
- Read [the background rest alarm](../work-record/rest-alarm-background/) and D46 before changing timed background behavior.
  A scheduled notification does not prove app code executed. The working rest alarm queues
  a pre-rendered silence-plus-beep track; it avoids needing CPU at a chosen future instant.
  Ducking is deliberately absent from that queued beep; early recovery plays live when the
  app runs, with the queued cap as a floor. Check actual callers and delivery, not just receivers.

## Local Codex preferences

Personal preferences live in `~/.codex/config.toml`, outside Git. On 2026-09-17 the user chose
an 872,000-token window (the installed Astra catalog's maximum), auto-compaction at 780,000,
and context used/remaining/window size in `tui.status_line`. The original config was backed
up beside it. The CLI reserves context headroom, so an effective budget can be smaller than
the configured window. Restart Codex to load changed settings; check the footer and `/status`.
These settings do not replace the checkpoint workflow in AGENTS. Model limits can change;
inspect the current model metadata before changing the window or switching models.

## Vendored agent skills

Two third-party Swift skills are copied into `.claude/skills/` unchanged, with their MIT licence.
`.agents/skills/` symlinks to them, so Claude and Codex read the same files. Project overrides
live in AGENTS (Task-specific guides), not in the skill files, so an update stays a clean copy.

| Skill | Source | Pinned commit | Upstream date |
|---|---|---|---|
| `swiftui-pro` | [twostraws/SwiftUI-Agent-Skill](https://github.com/twostraws/SwiftUI-Agent-Skill) | `f2920b63995263f57b3e198674e89a602efba6d2` | 2026-10-26 |
| `swiftdata-pro` | [twostraws/SwiftData-Agent-Skill](https://github.com/twostraws/SwiftData-Agent-Skill) | `8051f177a0076e7fd45bdf4ee687b070ba58fdc6` | 2026-10-19 |

Added 2026-10-31 after reading every file: plain Markdown, an icon and Codex `agents/openai.yaml`;
no scripts or hooks. To update, clone the source, read its diff since the pinned commit, replace
the folder contents (keep `LICENSE`), recheck the AGENTS overrides against the new text, and
update this table. Rejected alternatives and why are in
[the skills ticket](../work-record/agent-skills/issues/01-vendor-swift-skills.md).

Another 33, from `mattpocock/skills`, have their files in `.agents/skills/` and links in `.claude/skills/`;
`skills-lock.json` records their source. `setup-pre-commit` and `scaffold-exercises` were removed 2026-12-21: do not add the
first back, because Husky would take over the Git hooks path that runs the secret scan.

## Graft (removed 2026-12-04)

A code-map tool, used from 2026-09-17; why it went is in [agent-skills 07](../work-record/agent-skills/issues/07-agents-md-trim.md). Older tickets that mention `graft` describe that time.
