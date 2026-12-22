# Codex review — agent-skills 06, round 1

Reviewed `87ff4a87..d47e10a047f1f68f512abb6f37179d26fda99ba8` on
`ericlee4992/release-cross-check`. HEAD and the clean working tree matched the brief before review.
Scope: the hook, sync check, their tests, release instructions and recorded Fable trial. No app/server/config
changes; no Xcode or simulator run, as the brief requires. Only this report was added to the checkout.

## Findings

1. **P2 — Recognize a quoted script path before deciding that no upload ran.**
   `scripts/hooks/after-testflight-upload.sh:30` requires whitespace immediately after `testflight.sh`, so a closing
   shell quote prevents a match. A successful foreground invocation such as
   `bash "/tmp/Health App/release-build/scripts/testflight.sh" upload /tmp/Stacked-0.2.0-22-dd385f1f.xcarchive`
   returns no checklist even with the fixture's complete `Uploading …` and `UPLOAD OK:` output. Direct invocation
   of the same quoted absolute path also fails. These are normal invocations for this project's checkout layout,
   and the review brief explicitly asks about an absolute path containing a space.

   Reproduction: copy `upload-success.json`, replace only `tool_input.command` with either command, and feed the JSON
   to the hook. Both exit 0 with empty stdout. Controls with `bash scripts/testflight.sh upload …`,
   `./scripts/testflight.sh upload …`, and `cd "/tmp/Health App/release-build" && scripts/testflight.sh upload …`
   emit context. This is distinct from the settings command: its `$CLAUDE_PROJECT_DIR` quoting works.

   Suggested fix: recognize the executable as a shell token, including quoted paths, without executing the supplied
   command. Add successful single-quoted and double-quoted path cases, with and without the `bash` prefix.

2. **P2 — Tie the success marker to the upload invocation, not arbitrary output in a command list.**
   `scripts/hooks/after-testflight-upload.sh:37` and `:59–61` combine the first archive mentioned anywhere in stdout
   with any `UPLOAD OK:` line. They do not establish that this upload produced either one. A foreground command
   that inspects an old log and attempts a new upload can therefore announce success for the old build after the
   new upload fails:

   ```sh
   cat /tmp/previous-upload-output.log; scripts/testflight.sh upload /tmp/Stacked-0.2.0-23-dd385f1f.xcarchive || true
   ```

   Feed a `PostToolUse` payload with that command and this stdout (no real upload was performed):

   ```text
   Uploading Stacked-0.2.0-22-dd385f1f.xcarchive
   UPLOAD OK: Upload succeeded (previous run)
   Uploading Stacked-0.2.0-23-dd385f1f.xcarchive
   testflight: upload failed
   ```

   Actual: exit 0 and context claiming `the TestFlight upload of Stacked 0.2.0 (22) succeeded`, directing the session
   to check build 22. This violates the successful-upload trigger and selects the wrong release. The existing
   failed-pipeline test has no old success marker, so it does not exercise this case.

   Suggested fix: restrict definite-success context to supported, unambiguous invocation/output combinations and
   associate the archive and completion marker with that invocation. For compound commands whose output cannot be
   attributed safely, emit a conditional reminder to inspect the result, without asserting success or selecting an
   old build. Add an old-log-plus-failed-upload regression case and a multiple-upload case. Keep the skill's
   instruction to run the upload as its own command.

3. **P2 — A failed checkout status query must fail the sync check.**
   `scripts/release-sync-check.sh:107`, `:122` and `:137` use an empty command-substitution result as proof of a clean
   worktree without checking `git status`'s exit code. Git errors usually produce no stdout, so these paths report
   success when the check could not run, contrary to the script's contract and DEVELOPMENT's new description.

   Reproduced in isolated fixture repositories, leaving real checkouts untouched:

   - Replace the fixture home's `.git/index` with `broken`. Direct `git status --porcelain` exits 128 with
     `fatal: .git/index: index file smaller than expected`; the sync check prints `the home checkout is clean` and
     exits 0 with `SYNC CHECK: clean`.
   - The same corruption in the detached archive clone prints `the archive checkout has no tracked changes` and
     also exits 0.
   - Register the release branch in a worktree, then remove that fixture directory without pruning its registration.
     `git status` fails because the directory is missing, yet the script prints `the release worktree is clean`
     for that nonexistent path and exits 0.

   Suggested fix: capture each status result and its exit code separately; only an exit-0 empty result is clean.
   Report a FAIL with the affected path on errors. Apply the same distinction to `worktree list` before treating
   an empty result as an archived workspace. Add fixtures for failed status and stale worktree registrations.

4. **P2 — Do not discard CI runs when their ancestry check errors.**
   `scripts/release-sync-check.sh:206` treats every nonzero `git merge-base --is-ancestor` result as an unrelated run.
   Exit 1 means not an ancestor; exit 128 can mean the run's SHA is unavailable locally. For example, main may advance
   after the initial fetch and before `gh run list`; the newest run's commit is then absent from the local object
   database. Its failure or pending status is silently ignored, and an older green run can make the whole check clean.

   Reproduction: in the isolated fixture, stub `gh run list` to return a newest completed/failure run at
   `aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa` (not a local object), followed by a completed/success run at the known
   main tip. For both workflows, the script skips the failed run and reports the older success; exit 0,
   `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))`. A newest failure at a known SHA correctly exits 1, confirming that
   the problem is specifically the ignored ancestry error. The supplied sync tests disable CI entirely.

   Suggested fix: distinguish ancestry exit 1 from errors. Refresh/retry when appropriate or report FAIL because
   the newest run cannot be classified; never silently fall back to green after an error. Add stubbed CI tests for
   unknown SHA, newest failure, running, cancelled, empty runs and `gh` failure.

## Verification and review observations

| Check | Result |
|---|---|
| `scripts/hooks/test-after-testflight-upload.sh` | 10/10, exit 0 |
| `scripts/test-release-sync-check.sh` | 20/20, exit 0 |
| `scripts/release-sync-check.sh 0.2.0 22` | Exit 0, `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))` |
| `scripts/check-secrets.sh --all` | Exit 0, clean |
| `git diff --check 87ff4a87..HEAD` | Exit 0 |
| `bash -n` on both scripts and both test scripts | Exit 0 |
| Relative file links in changed Markdown files | 144 checked, 0 missing; template placeholders excluded; anchors not validated |

The live sync run read `origin/main` at `87ff4a87`, identified the shipped commit as `dd385f1f`, verified the archive
and checkout positions, and reported GitHub Tests `47461619605` and Server `47461619696` successful. It resolved
3 release-record links and 90 STATE links. This validates the published build-22 state, not the still-unmerged
branch's future handoff.

Additional checks:

- Ten synthetic hook command/output combinations: the three supported spelling controls emitted context; two
  quoted-path controls missed it (finding 1); redirected output and truncated output emitted nothing; failed
  `|| true` and failed pipeline controls emitted nothing; the old-log/failed-upload case falsely emitted success
  (finding 2). Every hook invocation exited 0. Separate timeout and interrupt `PostToolUseFailure` payloads were
  silent, exit 0. Redirected/truncated output is another coverage limit: a foreground exit 0 alone is insufficient
  for this hook to fire; document that limitation alongside the foreground requirement.
- Executed the exact settings command with `$CLAUDE_PROJECT_DIR` pointing through a temporary `Health App` symlink:
  successful context, exit 0. Thirty ordinary Bash payloads were silent, exit 0, averaging 7.6 ms per process here.
- Eleven isolated sync scenarios: baseline, three checkout error scenarios, and seven CI scenarios. Baseline and
  known-SHA success passed; known-SHA newest failure, empty runs and `gh` failure exited 1; in-progress produced
  warnings; cancelled newest fell back to the older success as documented. The three checkout error scenarios and
  unknown-SHA CI scenario incorrectly exited 0 (findings 3–4). Temporary fixtures were removed afterward.
- The supplied tests exercise their stated positive/negative messages, including the wrapped Updated paragraph.
  They lack the regressions above. The RESUME HERE stale test also changes Updated, though its message assertion
  ensures the RESUME HERE check really fired. Hook fixture session/tool identifiers and filesystem paths are
  synthetic; the archive SHA is already public release data.

The script derives the shipped SHA from archive names, requires one distinct SHA, and reads records from
`origin/main`, which is appropriate after step 10 publishes them. Its Updated/first-three-bullets checks are
presence checks, not semantic verification of every current-state claim; the Fable brief supplies that second
layer and explicitly checks superseded steps and dropped open items.

The hook performs no network or repository writes. The sync script uses read operations and `git fetch` to update
local remote-tracking metadata; it does not push, change branches, upload, deploy or operate accounts. Ordinary
Git status/index refresh metadata is possible. The fixture tests write only their temporary repositories.

The release skill, Fable brief, Paseo/Buzz instructions, DEVELOPMENT, README and AGENTS agree on steps 10–11,
report/fix/re-check ownership, report paths and `claude/claude-fable-5-2`, `auto`, `high`. The Fable scope permits
only its report edit and excludes phone/account/upload/deploy actions. DEVELOPMENT's “silent for everything else”
wording omits the deliberate conditional background reminder; align that wording when fixing the hook.

The committed Fable report contains three substantive rounds with checked SHAs, commands and relevant outputs,
rather than only a verdict. Its three record findings are reflected in this diff (cleanup status, omitted Paseo
items, README release status); its fourth finding led to the wrapped-Updated fix and tests. The final trailing-space
observation is also addressed by whitespace normalization and the twentieth test. The two explicitly retained
historical caveats have recorded reasons. The trial is clear about testing published build-22 records first and
unmerged branch records afterward. I inspected that evidence and reran the script checks; I did not independently
replay the nested Claude session or start another Fable agent.

Verified: the checks and reproductions above, at `d47e10a0`.
Not verified: a real upload firing the hook, Claude/Paseo session loading, post-merge state, phone, Apple accounts,
live deployment, or app/UI behavior. No upload/archive command, commit or push was run.
Known flaky: none observed in this script/doc scope.

Verdict: not clear
