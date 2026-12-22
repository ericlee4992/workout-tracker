# Codex review — agent-skills 08, round 1 (upload with an App Store Connect API key)

You are the independent reviewer (T6). Claude implemented. Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/remove-my-settings`,
branch `ericlee4992/asc-key-upload`. **Diff range: `2375d8d2..HEAD`.**

Read first: `AGENTS.md`; the ticket `work-record/agent-skills/issues/08-asc-key-upload.md`; `docs/DEVELOPMENT.md` →
"TestFlight build checklist"; the testflight-release skill's step 9.

Review questions:
1. **Secrets and safety (highest).** `scripts/testflight.sh` `load_auth`, `auth_summary`, `key_failure`: can the key's
   contents, the issuer ID or a full key ID reach output, logs we keep, the repo or a command line beyond the key's path
   and IDs? Is the mode check right (600/400 only)? Could the script ever upload with the Xcode account when a key is set
   up, or with a different key than `uploadKeyId` names?
2. **Failure classification.** `key_refused` patterns and exit 3 vs exit 2 vs exit 1: can a key refusal be misread as
   an ordinary failure, or an ordinary failure (or a build number like 1403) as a refusal? The account path's exit 2 must
   be unchanged when no key is set up. Note the archive step now also uses the key.
3. **Bash correctness.** macOS bash 3.2 with `set -euo pipefail`: the empty-array expansion
   `${auth_args[@]+"${auth_args[@]}"}`, `${auth_key: -4}`, the `python3` JSON read (a non-object, non-string values),
   `die` inside command substitution.
4. **Tests.** `scripts/test-testflight-auth.sh` (stub `xcodebuild`): does each case fail if its behaviour regresses?
   What is untested (the archive path's arguments)?
5. **Docs** say no more than the script does.

Run: `scripts/test-testflight-auth.sh`, `scripts/hooks/test-after-testflight-upload.sh`, `scripts/test-release-sync-check.sh`,
`bash -n scripts/testflight.sh`, `scripts/testflight.sh auth`. No app build or UI tests (no app change). Do **not** run
`archive` or `upload`, read the real key files, or print the contents of `~/.appstoreconnect/` (you may check fields exist).

Rules: modify nothing but the report; no phone, Apple account, uploads, deploys, pushes or desktop control.

Write `work-record/agent-skills/codex-review-08.md`: numbered findings (P0–P3, file:line, scenario, fix), what you ran with
exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`.
