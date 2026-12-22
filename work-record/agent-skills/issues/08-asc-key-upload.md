# 08 — Upload with an App Store Connect API key (the Xcode sign-in keeps expiring)

Status: **done** — Claude implemented; Codex (`codex/gpt-6.2-astra`, agent `417ed00b`) clear in round 5; merged into
`main` 2026-12-05. The first real upload with the key was build 24's (2026-12-21, exit 0).
Type: task (release tooling; no app change)
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/remove-my-settings` (Paseo `wks_ada8d733d3c546b6`), branch
`ericlee4992/asc-key-upload` off `main` `2375d8d2`.

## The user's request (2026-12-05)

After build 23's upload stopped on exit 2 (Xcode not signed in to App Store Connect): "signed in. but i need to know
why this keeps happening. it's inconvenient." Told why (the upload uses the Xcode account's session, which Apple ends
on its own schedule — twice in 14 hours, builds 22 and 23) and offered an API key: "set it up for the sign-in expiring
problem". Asked which role, the user chose **Admin** (cloud signing).

## Findings before building

- `scripts/testflight.sh` archives and uploads with `xcodebuild … -allowProvisioningUpdates`, which signs in with the
  Xcode account; signing is **cloud** signing (this Mac has no local Apple Distribution certificate).
- The Mac already has an API key for the TestFlight feedback script (`~/.appstoreconnect/stacked.json` `keyId`,
  `issuerId`, `appId`; the key in `~/.appstoreconnect/private_keys/`). Probe 2026-12-05: a local export (destination
  `export`, nothing uploaded) of build 23's archive with that key failed — "Cloud signing permission error", "No signing
  certificate "iOS Distribution" found" (exit 70). So a new key with the Admin role is needed (the user creates it).

## Acceptance criteria

1. With `uploadKeyId` in `~/.appstoreconnect/stacked.json` and its `.p8` in `~/.appstoreconnect/private_keys/` (mode
   600), `archive` and `upload` pass `-authenticationKeyPath/-authenticationKeyID/-authenticationKeyIssuerID`; without
   it, the Xcode account as before (exit 2 unchanged).
2. A refused key exits 3 with a plain message; never a silent fallback. A half-done set-up stops (exit 1).
3. Nothing secret printed or committed: the key and IDs stay outside the repo; only the key ID's last four characters
   are printed; the issuer is never printed.
4. `scripts/testflight.sh auth` reports which sign-in is used.
5. Tested without reaching Apple (`scripts/test-testflight-auth.sh`, a stub `xcodebuild`); then a live check with the
   user's new key: a local export of build 23's archive with destination `export` (signed, nothing uploaded).
6. Docs: DEVELOPMENT (the key set-up), the testflight-release skill's step 9 (exits 2 and 3). Codex review clear.

## Progress

- 2026-12-05: implemented (`scripts/testflight.sh`: `load_auth`, `auth_summary`, `key_refused`, `key_failure`, `auth`;
  `scripts/test-testflight-auth.sh` 19/19 `ALL OK`, exit 0; DEVELOPMENT, the skill). Waiting on the user's new Admin
  key for the live check.
- 2026-12-05: the user created an **Admin** Team key (`…L99U`) and put it in `~/.appstoreconnect/private_keys/`; Claude
  set it to mode 600 (it arrived 644 — the script would have refused it) and added `uploadKeyId` to
  `~/.appstoreconnect/stacked.json` (mode 600; its other fields kept). `scripts/testflight.sh auth` → "signing in with
  the App Store Connect API key …L99U". **Live check:** a local export of build 23's archive with only the new key
  (destination `export`, `-allowProvisioningUpdates`, nothing uploaded) → `** EXPORT SUCCEEDED **`, exit 0; the IPA is
  signed by the team's Apple Distribution certificate (cloud signing). The probe's files were deleted. The first real
  upload with the key is the next release's.

### Codex round 1 — not clear (1 × P1, 3 × P2, 1 × P3)

[Report](../reviews/codex-review-08.md) (agent `417ed00b`). Fixes, all in `scripts/testflight.sh` and its test:

1. **P1 — a present but invalid `uploadKeyId` (a number, null, "") fell back to the account.** `load_auth` now asks
   Python to validate the JSON values themselves (types and full formats with `re.fullmatch`) and hand Bash one checked
   line; only a missing config or a missing `uploadKeyId` key means the account. Tests: `uploadKeyId` 1234567890, null,
   "", a 9-character ID; an issuer with a newline and more; an issuer that is a number — each exit 1.
2. **P2 — full IDs in kept logs and output.** Xcode's output goes through `mask_ids` (the key ID → `…` + its last four,
   the issuer → `<issuer>`) before `archive.log`/`upload.log`, with xcodebuild's own status kept (`PIPESTATUS`); the
   wrapper's own messages show the key file as `AuthKey_…<last four>.p8`. The test's stub echoes its command line as
   Xcode does; tests check the kept logs and both streams on success and on a refusal, and the wrapper's errors.
3. **P2 — the refusal classifier.** Case-sensitive App Store Connect codes (`NOT_AUTHORIZED`, `FORBIDDEN_ERROR`), HTTP
   status lines (`HTTP/1.1 401`, `status code 401`, `statusCode: 403`) and authentication-specific phrases; no bare
   "forbidden". Tests: `HTTP/1.1 401 Unauthorized` → exit 3; "error: cannot find 'Forbidden' in scope" → exit 1;
   "build 1403" → exit 1.
4. **P3 — a symbolic link.** Rejected explicitly (exit 1); test with a link to a 600 file.
5. **P2 — weak tests.** Exact flag/value pairs (path, ID, issuer) for **upload and archive** (the test repository has a
   minimal `project.pbxproj`; the stub's ARCHIVE SUCCEEDED gets past xcodebuild), no key argument at all for the
   account. Mutation check: removing the issuer pair, a wrong key ID, removing archive's key arguments, removing the
   masking — each now fails the test (3, 3, 2, 4 FAIL lines).

Verification: `scripts/test-testflight-auth.sh` 34/34 `ALL OK`, exit 0; `scripts/hooks/test-after-testflight-upload.sh`
and `scripts/test-release-sync-check.sh` pass; `bash -n` ok; `scripts/testflight.sh auth` → "…L99U". The live export
(round 0) used the same arguments; not repeated (unchanged flags; nothing uploaded either way).

### Codex round 2 — not clear (5 × P2)

[Report](../reviews/codex-review-08b.md). Fixes:

1. **A config link to nothing selected the account.** A dangling `stacked.json` link now stops (exit 1). Test.
2. **An unwritable log let Xcode start and left an old success line.** `run_xcodebuild` truncates the log before Xcode
   starts (else "nothing was started", exit 1) and checks both pipeline statuses; a log that fails after Xcode started
   is reported as an unknown result ("check App Store Connect before running it again"). Test: a read-only log holding
   an old "Upload succeeded" → exit 1 and xcodebuild never invoked.
3. **The issuer mask was case-sensitive.** Masking is now a Python filter, case-insensitive for the key ID and issuer.
   Test: the issuer in capitals in a diagnostic → masked in the log and the excerpt.
4. **Classifier.** Quoted codes (`HTTP status code '403'`) are refusals (exit 3); Xcode's local "Invalid authentication
   key credential specified (…invalidPEMDocument)" (reproduced with a throwaway key) is a damaged or wrong key file
   (exit 1, "could not read the API key file"), checked before refusals; the broad "invalid … key" phrase is gone.
   Tests for both, on upload and archive.
5. **Archive tests could pass without Xcode.** A fresh argument capture per run; `pair` and `no_ids` require their
   files to exist; the stub makes the `.xcarchive` folder so the archive check runs, and the tests require its message.
   This exposed a silent exit in `check` (an archive with no app: `ls | head` under `pipefail` ended the script before
   "no app in the archive") — fixed with `|| true`.

Verification: `scripts/test-testflight-auth.sh` 44/44 `ALL OK`, exit 0; the hook and sync-check tests pass; mutation
check — skipping archive's xcodebuild, dropping the log pre-check, a case-sensitive mask, dropping the unreadable-key
check, dropping the broken-link check — each fails the test (6, 3, 2, 3, 2 FAIL lines).

### Codex round 3 — not clear (2 × P2)

[Report](../reviews/codex-review-08c.md). Fixes:

1. **A config the script may not look up selected the account** (`-e`/`-L` are false without search permission). The
   lookup is now Python's: only `FileNotFoundError` from `lstat` means the account; any other error stops ("cannot be
   looked up", exit 1); a link to nothing is caught when opening ("a symbolic link to a missing file"). Test: the
   config's folder at mode 000 → exit 1.
2. **A partly written last log line could pass silently** (an unbuffered text writer ignores a short write). The mask
   is now a binary, buffered writer flushed per line, which raises on a short write; `run_xcodebuild` then reports the
   result as unknown ("check App Store Connect before running it again"). Test: a 2 KB file-size limit inside the final
   line that ends "Upload succeeded." → exit 1 with that message. DEVELOPMENT distinguishes a log that cannot be opened
   (Xcode never starts) from one that fails while Xcode runs (unknown result).

Verification: `scripts/test-testflight-auth.sh` 46/46 `ALL OK`, exit 0; hook and sync-check tests pass; mutation check
— the round-2 writer (unbuffered text) and an `lstat` that treats every error as "absent" each fail the test.

### Codex round 4 — not clear (1 × P2)

[Report](../reviews/codex-review-08d.md). **With `PYTHONUNBUFFERED=1` inherited, a short last write could still pass.** The mask
now writes every line with `os.write` in a loop until all bytes are taken (a partial write is retried; the retry's
error fails the filter), independent of buffering, and both of the script's Python calls run with `-E` (PYTHON*
settings ignored). Test: the short-write case in both modes (default and `PYTHONUNBUFFERED=1`), plus a control that
fits under the same limit and uploads OK. Mutation: the round-3 writer fails the `PYTHONUNBUFFERED=1` case.
Verification: `scripts/test-testflight-auth.sh` 48/48 `ALL OK`, exit 0; hook and sync-check tests pass.

### Codex round 5 — clear

[Report](../reviews/codex-review-08e.md): the short final write is resolved in both buffering modes (the cut log reports an
unknown result; the control uploads OK; a three-bytes-per-write fixture keeps the whole, masked output). No new findings.

## CI after the merge

GitHub Tests 47541600964 on `main` `5c03175b`, attempt 1: **failure** — three timing tests on a slow runner (the Unit
plan took 470 s, single tests 183 s and 419 s): `SeedingTests.reconcileIsCheapOnceSeeded` (`perRun < 0.05`),
`WorkoutActivityContentTests.pauseAndResumeOnTheCardDriveTheCardioSegment` (±2 s) and
`theTickRunsTheScreensCheckWhileTheScreenOwnsTheWorkout` (tick counts). No app or test code changed since the green
`2375d8d2` (`git diff --stat 2375d8d2..5c03175b -- WorkoutTracker WorkoutTrackerTests …` empty). Attempt 2 (rerun of
the failed job): **success**. Known flaky on a slow CI runner; not filed.

