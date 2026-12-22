# Codex review 09 — STATE size warning, round 2

Reviewed `ea65ef4e..b041b55c` on `ericlee4992/state-size-check`. The worktree started clean and HEAD matched the upstream tracking ref.

## Finding

1. **P1 — The secret test can still write to the caller's repository when isolation fails.** `scripts/test-check-secrets.sh:6-11`. The new `unset $(git rev-parse --local-env-vars)` hides a failed Git command. In a disposable outer repo with an absolute `GIT_INDEX_FILE`, I made only that Git query exit 128. The suite printed 14 passes and exited 0 despite Git tree errors. It added `seed` and `committed.txt` to the outer index with objects missing from the outer repo. The size suite exited 1 safely under the same fault.

   The adjacent unchecked fixture setup has the same consequence. With a failing `mktemp` stand-in, the secret suite continued in the caller's directory, changed the local identity, committed a previously staged file with `seed`, deleted an existing untracked `case.txt` and left the synthetic secret staged. It again exited 0. This second path predates the fix and matters to the same isolation guarantee.

   Use the size suite's checked environment capture and unset. Require successful temporary directory creation, entry and Git initialization, and verify the fixture root and Git directory before configuring identity or writing test files. Stop on setup or fixture commit failures. Add both failure probes inside a disposable outer repo, requiring nonzero exits and unchanged HEAD, config, index and file contents.

## Round 1 rechecks

All eight original reproductions passed. The finding above concerns the additional change to the secret test.

- **1 — Caller isolation.** Ran each suite separately with an absolute outer index and with an absolute outer Git directory and worktree. All four runs exited 0 (20/20 size cases with recursion disabled and 14/14 secret cases each time). Outer HEAD, index, config, status and staged, modified and untracked file checks matched before and after. All four snapshot diffs exited 0.
- **2 — Activation.** This clone now resolves `core.hooksPath` to `scripts/git-hooks`. Git listed both hooks and `git hook run` for each exited 0 with a clean staged scan. I made no config changes here.
- **3, 5 — Hook execution.** In a linked worktree with spaces, renaming STATE away exited 0. Renaming 130 lines into place with a shorter disk copy warned and exited 1 in both normal and literal modes. Clean commits with inherited errexit and literal pathspecs warned, scanned and exited 0. An inherited-errexit commit with a synthetic key warned, named the detector and exited 1.
- **4, 6 — Counting.** A partial blob read followed by exit 128 produced a diagnostic and checker exit 2. An empty blob and 120 unterminated lines each exited 0. A 121-line file without its final newline warned and exited 1.
- **7 — Regression sensitivity.** Making a copied hook exit 2 before scanning when `leak.txt` existed failed both refusal assertions and the suite exited 1.
- **8 — Merges.** Two automatic `--no-ff` merges both warned and scanned. The clean merge committed (exit 0). The synthetic key stopped the second merge (exit 1) with HEAD unchanged.

## Verification

- `scripts/test-check-state-size.sh` passed 21/21, exit 0. `scripts/test-check-secrets.sh` passed 14/14, exit 0. `scripts/check-secrets.sh --all` exited 0.
- `git diff --check ea65ef4e..HEAD`, `bash -n` for all five changed scripts and hooks, and the ticket's report link check exited 0.
- Probes used disposable repositories on macOS with system and global Git configuration disabled. Ubuntu CI was not run.

Verdict: not clear
