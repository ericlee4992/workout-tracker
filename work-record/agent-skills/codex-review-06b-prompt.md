# Codex review — agent-skills 06, round 2 (fixes)

Same rules, reading list and run list as [round 1's brief](codex-review-06-prompt.md). Your round-1 report:
[codex-review-06.md](codex-review-06.md) (4 × P2). **Diff since the reviewed commit: `d47e10a0..HEAD`** (the tip
named in the send line; `3dbe82c0` plus this brief). The ticket's "Codex round 1" section lists each fix and its tests.

## Finding → fix → regression test

1. **Quoted script path** — `scripts/hooks/after-testflight-upload.sh`: the command is matched with its quotes
   removed (`plain`); the single-upload pattern `single_re` allows an absolute or `~/…` path (spaces allowed once
   unquoted) or a relative path without spaces, optional `bash`/`sh`, optional leading `cd <dir> &&`. Tests in
   `scripts/hooks/test-after-testflight-upload.sh`: `dq-bash`, `sq-direct`, `cd-first`, `home-path` (payload
   variants built in a temp dir from `fixtures/upload-success.json`).
2. **Output attribution** — definite success only when the command is a single upload and its stdout has exactly one
   `Uploading <the command's archive>` line and ends with `UPLOAD OK:`; version and build come from the command's
   archive. Any other command that printed `UPLOAD OK` gets a conditional reminder that asserts no success and names
   no build; the background reminder now needs the single-upload shape. Tests: `old-log` (your reproduction),
   `two-uploads`, `other-archive-output` (conditional only); `redirected`, `echo-trick` (silent).
3. **Status errors** — `scripts/release-sync-check.sh`: `status_of` (0 clean / 1 changed / 2 could not check) for the
   release worktree, home and archive checkouts; `git worktree list` failure and a registered-but-missing worktree
   FAIL; `symbolic-ref` errors and an unreadable HEAD FAIL. Tests in `scripts/test-release-sync-check.sh`: corrupt
   index in home and in the archive clone; worktree removed without prune.
4. **CI ancestry errors** — `merge-base --is-ancestor`: exit 1 skips an older run; any other exit FAILs ("its commit
   is not in the local repository — git fetch and run again"). Tests with a stub `gh` on `PATH`: newest green, newest
   failure, unknown commit (your reproduction), running + older green (WARN, exit 0), cancelled + older green, no
   runs, `gh` failing.

Also: DEVELOPMENT's hook paragraph names the conditional reminder and that redirected output gets nothing (your
note); testflight-release step 9 says "as its own foreground command with its output on screen".

## Evidence to inspect

- `scripts/hooks/test-after-testflight-upload.sh` 19/19, `scripts/test-release-sync-check.sh` 30/30, both exit 0.
- The new cases fail against the round-1 versions (`git show d47e10a0:<script>` beside the new test): 9 FAIL lines.
- `scripts/release-sync-check.sh 0.2.0 22` → `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))`.
- End-to-end nested `claude -p` rerun with the new hook (ticket): nothing after an exit-2 stub upload; the checklist
  after the successful stub upload.

## What to run

Both test scripts; `scripts/release-sync-check.sh 0.2.0 22`; your own hook payloads for the new matching (quoted,
compound, redirect, background); `scripts/check-secrets.sh --all`; `git diff --check d47e10a0..HEAD`. No Xcode build.

Report: `work-record/agent-skills/codex-review-06b.md`, same format, last line exactly `Verdict: clear` or
`Verdict: not clear`.
