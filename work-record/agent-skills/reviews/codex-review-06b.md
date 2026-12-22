# Codex review — agent-skills 06, round 2

Reviewed `d47e10a0..772b496e8dff504239cae1487ba32fe306bc4cef` on
`ericlee4992/release-cross-check`. The branch, HEAD and clean working tree matched the brief before review.
Same report-only scope as round 1; no Xcode build, simulator, upload, archive, commit or push.

## Findings

1. **P2 — The single-upload matcher still mistakes a log-reading command for an upload.**
   `scripts/hooks/after-testflight-upload.sh:33–45`, especially `single_re` at line 43.
   Removing all quotes loses shell-token boundaries, and the absolute-path alternative
   `~?/[^;&|<>`$]*/` allows spaces and `#`. It can therefore consume a different executable, its arguments and a
   shell comment as though they were one script path. This leaves round-1 finding 2 incompletely fixed.

   Reproduced with an actual harmless shell command, not just invented stdout: write the existing success fixture's
   stdout to a temporary `previous-upload-output.log`, then run:

   ```sh
   /bin/cat /tmp/previous-upload-output.log # scripts/testflight.sh upload /tmp/Stacked-0.2.0-22-dd385f1f.xcarchive
   ```

   The reproduction used the temporary log's actual path. Bash exits 0 and executes only `/bin/cat`; everything
   after `#` is a comment. Feeding that command and its captured stdout to the hook returns exit 0 and:

   ```text
   after-testflight-upload hook: the TestFlight upload of Stacked 0.2.0 (22) succeeded (Stacked-0.2.0-22-dd385f1f.xcarchive).
   ```

   A release session inspecting an earlier upload log can thus receive a definite success checklist without
   performing an upload. The output's single `Uploading` line, matching archive basename and final `UPLOAD OK:`
   do not establish attribution when the invocation check accepts the comment. The new `echo-trick` test cannot
   catch this: its stdout contains no success marker, so it exits at the output gate regardless of the command
   parser's correctness.

   Suggested fix: tokenize the supported shell forms without evaluating them, preserving quoted path boundaries
   and recognizing comments/operators. Require the executable token itself (optionally after `cd … &&` and an
   interpreter token) to be `testflight.sh`, followed by `upload` and one archive argument. Treat unsupported or
   ambiguous forms conservatively. Add the log-read-with-comment case using real captured output, and retain the
   successful quoted-path tests. Do not address this only by excluding `#`; the underlying issue is treating
   several unquoted tokens as one absolute path.

## Earlier findings

| Round-1 finding | Round-2 result |
|---|---|
| 1. Quoted executable paths missed | Fixed for the requested direct, interpreter-prefixed and leading-`cd` forms; supplied and independent payloads emit the build-specific checklist. |
| 2. Arbitrary output attributed to an upload | Partially fixed. The original old-log/failed-upload reproduction and multiple-upload cases now receive only conditional context. The invocation gap above still permits false definite success. |
| 3. Failed Git status treated as clean | Fixed. `status_of` separates clean, dirty and error; worktree-list and missing-worktree failures are handled. Corrupt-index and missing-worktree regression cases pass. |
| 4. Failed CI ancestry check skipped | Fixed. Exit 1 skips an unrelated/older commit; other failures stop classification with FAIL. The unknown-SHA regression and the six other CI cases pass. |

## Verification

| Check | Result |
|---|---|
| `scripts/hooks/test-after-testflight-upload.sh` | 19/19, exit 0 |
| `scripts/test-release-sync-check.sh` | 30/30, exit 0 |
| `scripts/release-sync-check.sh 0.2.0 22` | Exit 0; `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))` |
| `scripts/check-secrets.sh --all` | Exit 0; clean |
| `git diff --check d47e10a0..HEAD` | Exit 0 |
| `bash -n` on the hook, sync script and both test scripts | Exit 0 |
| Relative file links in changed Markdown | 105 checked, 0 missing; template placeholders excluded; anchors not checked |

The live sync check read `origin/main` at `87ff4a87`, identified shipped commit `dd385f1f`, and verified the checkout
positions and archive. GitHub Tests `47461619605` and Server `47461619696` were successful. The check resolved 3
release-record links and 90 STATE links. This is the published build-22 state, not proof of the future merged state.

Eleven independent hook payload cases all exited 0: quoted direct, quoted `bash` and leading `cd` produced definite
success; a successful pipeline produced conditional context; redirected output was silent; a quoted background
upload produced the background reminder; a compound background command was silent; the original old-log/failed
upload case produced conditional context. Three log-read/comment variants incorrectly produced definite success.
The additional actual-shell reproduction above confirmed the failure using captured output; only `cat` executed.

The added sync regressions assert both exit code and the relevant error message. CI tests now cover real ancestry
checks against fixture repositories with stubbed GitHub output, including the previously missing unknown-SHA case.
The docs consistently describe the foreground/output requirement, conditional reminder and error-as-FAIL behavior;
the claim that definite success requires a single upload remains incorrect because of the finding above.

Verified: the script checks, link checks and reproductions above at `772b496e`.
Not verified: the author's nested-Claude rerun (the ticket records its result, but I did not replay it), a real
upload firing the hook, post-merge state, phone, Apple accounts, live deployment or app/UI behavior. Temporary probe
files were removed; only this report was added to the checkout.
Known flaky: none observed in this scope.

Verdict: not clear
