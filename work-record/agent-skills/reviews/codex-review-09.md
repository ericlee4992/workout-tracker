# Codex review 09 — STATE size warning, round 1

Reviewed `b7c4ad76..ea65ef4e` on `ericlee4992/state-size-check`. HEAD matched the upstream tracking ref and the worktree started clean.

## Findings

1. **P1 — The test can overwrite the caller's index or commit their files.** `scripts/test-check-state-size.sh:5-9,38-44`. Changing directories leaves Git's repository environment intact. In a disposable parent repo I staged a new file and ran the suite with only `GIT_INDEX_FILE` pointing to the parent's absolute index. All 11 checks passed (exit 0), yet the staged file became untracked, tracked files were staged for deletion and the fixture STATE was staged in the parent. With absolute `GIT_DIR` and `GIT_WORK_TREE` instead, the test changed the parent's identity and committed its untracked file as `seed` before failing (exit 1). Clear Git's repository-local variables using `git rev-parse --local-env-vars` before initializing the fixture. Fail closed on setup errors and verify the fixture's root and index before destructive commands. Regress with a disposable outer repo and assert its HEAD, config, index and files stay intact.

2. **P2 — The claimed automatic check is inactive in this clone.** `work-record/agent-skills/issues/09-state-size-check.md:19-20`. At review time `git config --show-origin --show-scope --get-all core.hooksPath`, `git hook list pre-commit` and `git hook run pre-commit` each exited 1. Git resolved the default hook path to the shared `.git/hooks/pre-commit`, which is absent. Ordinary commits here run neither check. Mark activation pending until the author enables the documented path and verifies hook discovery in this worktree. I left this clone's config unchanged per the brief.

3. **P2 — A warning can block a checkpoint and skip the scanner.** `scripts/git-hooks/pre-commit:4`. With the hook enabled and 130 staged lines, `env SHELLOPTS=errexit git commit -m inherited` printed the warning, exited 1 before the scanner and left HEAD unchanged. Explicitly ignore the size command's status with `|| :` while retaining the final scanner `exec`. Test inherited errexit with a clean oversized commit and a secret-bearing one, checking scanner output in both.

4. **P2 — A failed blob read can return success.** `scripts/check-state-size.sh:17-19`. The parent sees the status of `read`, losing the pipeline status inside process substitution. A test double for `git cat-file` that emitted one short line then exited 128 made the checker exit 0 silently for a staged 150-line file. A valid empty blob instead returned 2. Capture the counting pipeline in a checked command substitution with `pipefail`, then parse the counts, allowing zero bytes. Add both cases.

5. **P3 — Literal pathspecs silently disable the warning.** `scripts/check-state-size.sh:14`. With 140 lines staged, `git --literal-pathspecs commit -m literal` exited 0 and ran the scanner alone. Git treated `:(top)` as filename text. Run the diff from the repository root with a plain literal `docs/STATE.md` path, and cover this mode alongside the subfolder case.

6. **P3 — An unterminated final line is missed.** `scripts/check-state-size.sh:17`. Staging 120 newline-terminated lines followed by `last` without a newline exited 0. Count the last nonempty fragment as a line, for example with a byte-locale record counter and a separate exact byte count. Test 120 and 121 lines without a final newline.

7. **P3 — The secret regression accepts unrelated failures.** `scripts/test-check-state-size.sh:40-43`. In a fixture copy I made the hook exit 2 before the scanner whenever `leak.txt` existed. All 11 checks still passed (exit 0). Require the warning, the scanner's `leak.txt:1` and `[sk-api-key]` diagnostic, commit failure and unchanged HEAD. Check the hook's exact scanner status directly since Git can map hook failures to exit 1.

8. **P3 — Automatic merges bypass both checks.** `docs/DEVELOPMENT.md:10-13`, `scripts/git-hooks/pre-commit:1-5`. With the documented hooks path active, a clean `git merge --no-ff` bringing in 130 lines exited 0 with neither warning nor scanner output. Git uses `pre-merge-commit` for that path and this hooks directory only supplies `pre-commit`. Narrow “On each commit” to commits invoking the hook, or add a forwarding merge hook and a real merge test if automatic merges should be covered. The line and byte thresholds in AGENTS.md and DEVELOPMENT otherwise match the constants.

## Verification

- `scripts/test-check-state-size.sh` passed 11/11, exit 0. Repeated with global and system Git config disabled, 11/11, exit 0. The fixture sets its own identity. The Bash and GNU utility usage looks compatible with Ubuntu. No Linux runner was used.
- `scripts/test-check-secrets.sh` passed 14/14, exit 0. `scripts/check-secrets.sh --all` reported clean, exit 0.
- `git diff --check b7c4ad76..HEAD`, `bash -n` on all three changed shell files and the changed documentation link checks exited 0.
- Additional probes used disposable repositories. In a linked worktree with spaces in its path, renaming STATE away exited 0, renaming a 130-line file into place with a shorter working copy warned and exited 1, and `git commit --only` warned, scanned and committed (exit 0). Under default Bash options a missing size script printed a diagnostic but preserved scanner behavior for clean and synthetic-secret commits (exits 0 and 1 respectively). The size checker runs as a child and cannot overwrite the hook's environment. Other probe results appear above.

Verdict: not clear
