# 08 — Upload with an App Store Connect API key (the Xcode sign-in keeps expiring)

Status: **in progress** — Claude implements; Codex (`codex/gpt-6.2-astra`, agent `417ed00b`) reviews (T6).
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

