# 06 — After a TestFlight upload: a sync check and a Fable cross-check, triggered by a hook

Status: **done** — Codex clear (round 3); merged into `main` 2026-12-04. Claude implemented; Codex reviewed (T6).
Type: task
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/release-cross-check` (Paseo workspace `wks_afdf97e117f40a52`), branch
`ericlee4992/release-cross-check` off `origin/main` `87ff4a87`.

## The user's request (2026-12-04, their words)

> also, can we add a hook so that whenever we upload a build to testflight, you automatically check that everything
> is up to date and also cross check with Fable.

Their choices (asked in the session that shipped 0.2.0 (22)):
- **Fable's role: "Report; I fix"** — a Fable 5.2 agent writes a report of mismatches; the release session (the author
  of the records) fixes them and Fable re-checks until clear, like a review round. Fable modifies nothing but its report.
- **Trigger: "After a successful upload"** — the hook fires when `scripts/testflight.sh upload` exits 0 ("UPLOAD OK" /
  "Upload succeeded"); a failed upload (e.g. exit 2, the expired App Store Connect session) does not trigger it.

## Background

- Precedent: after build 21 a Fable agent (Buzz's Mac-fable) cross-checked the handoff and found real gaps (commit
  `2c72a0fe`: "handoff cross-check fixes (Mac-fable) — CI commit named, all worktrees and branches listed, prototype
  tag"). After build 22 the release session itself found a stale "Before this task" bullet, a release-checkout commit
  from the previous build and a superseded "add build 21" step in STATE (`c68ea9e5`). That is what this check is for.
- **Timing constraint:** at the moment the upload succeeds, the records are not yet written (testflight-release step
  10: the record's upload line, STATE's top, `main` fast-forward, GitHub Tests). So the hook must not run the
  cross-check itself at that moment; it injects the after-upload checklist into the session, which does step 10 and
  then the check (deterministic script, then Fable).
- Paseo can start a Fable agent: provider `claude`, model `claude-fable-5-2` (`list_models claude`).

## Design (proposed by the release session — confirm or improve while implementing)

1. **Hook** — project-level `.claude/settings.json` (checked in; the user's `~/.claude/settings.json` holds unrelated
   Orca hooks — do not touch it): a `PostToolUse` hook on `Bash` running `scripts/hooks/after-testflight-upload.sh`.
   It reads the hook's JSON on stdin; only when the command ran `testflight.sh upload` and succeeded (read the hook
   payload's exit status/output — verify what Claude Code's PostToolUse payload actually carries for Bash; DEVELOPMENT
   or the `update-config` skill may help) does it print the JSON that adds context (`hookSpecificOutput.additionalContext`)
   naming the checklist: finish step 10, run the sync check, start the Fable cross-check. Silent (exit 0, no output)
   for every other command. Fast; no network.
2. **`scripts/release-sync-check.sh <version> <build>`** — deterministic, read-only, exit non-zero with a list of
   problems:
   - `origin/main` = the release branch tip = the home checkout's `HEAD`; the home checkout and the release worktree
     are clean;
   - the release record `work-record/release/<version>-build-<build>.md` exists and has an "Upload succeeded" line;
   - STATE's *Updated* line and its first RESUME HERE bullets name build `<build>` (and no newer "waiting on the user —
     build N-1" step is left un-superseded — at least warn);
   - the archive checkout `~/orca/workspaces/Health App/release-build` is detached at the commit the record names;
   - the archive named in the record exists (warn only — `/tmp` is not durable);
   - GitHub Tests and Server on `main` (`gh run list`): the latest run on the record's shipped commit or later is
     green, or still running (then say so);
   - relative links in STATE and the record resolve.
   Unit-testable parts in a small test (a shell test with fixtures, or `node --test` like the server scripts) — choose
   the lightest that fits the repo.
3. **Fable cross-check** — a brief template (e.g. `docs/agents/release-cross-check.md` or inside the skill) for a Paseo
   agent `claude` / `claude-fable-5-2` (thinking high), started in the release worktree's workspace with
   `notifyOnFinish`: read STATE as a fresh session would, the release record, the shipped tickets and the last record;
   compare every claim with Git (branches, tags, worktrees, `git worktree list`, `paseo workspace ls`), the files, CI
   and the archive checkout; write `work-record/release/fable-crosscheck-<version>-build-<build>.md` with numbered
   findings and a last line `Verdict: clear` / `Verdict: not clear`; modify nothing else; no phone, account, upload,
   deploy or desktop control. Reuse one Fable agent per release; the release session fixes and re-sends until clear.
4. **Skill + docs** — `.claude/skills/testflight-release/SKILL.md` gets a step 11 (after "Record and hand over"):
   the sync check, then the Fable cross-check, fixes, re-check, the verdict written into the release record; "Done
   when" lines as in the other steps. `docs/agents/tools-paseo.md` (and `tools-buzz.md`: Mac-fable there) names the
   Fable agent; DEVELOPMENT's tooling section mentions the hook. AGENTS.md only if a rule changes (follow the
   `writing-for-agents` skill for agent-facing text).

## Acceptance criteria

- The hook adds the checklist after a successful `scripts/testflight.sh upload` and stays silent for anything else,
  including a failed upload — shown by feeding the hook script recorded payloads (success, exit 2, an unrelated
  command) in a test.
- `scripts/release-sync-check.sh 0.2.0 22` run against the current repository reports clean (build 22 is the shipped
  reference); a deliberately stale case (e.g. a fixture STATE naming build 21) fails with a clear message.
- The Fable brief is a file the skill points to; one trial run against build 22's records (the agent's real report
  committed) — the user sees it work once.
- The testflight-release skill, tools-paseo/tools-buzz and DEVELOPMENT describe the new step consistently.
- Codex review clear (one visible Codex agent in this workspace, review-round skill); docs-only parts need
  consistency/link checks; script tests run and recorded.

## Progress

- 2026-12-04: ticket written by the session that shipped 0.2.0 (22) (worktree `simple-unknown-machine`); implementer
  started in this workspace.
- 2026-12-04 (implementer, this workspace): built and checked as below. Commits `51041afd` (hook, sync check, tests),
  `6976e359` (step 11, the Fable brief, tooling docs, README, AGENTS.md pointer).

## What Claude Code's hook payload carries (verified before relying on it)

Probed with nested `claude -p` sessions (Claude Code 2.1.337, model haiku) and hooks that logged stdin:
- A Bash command that **exits 0** fires `PostToolUse` with `tool_response: {stdout, stderr, interrupted, isImage,
  noOutputExpected}` — **no exit code**.
- A command that **exits non-zero** (the probe: `exit 2`) fires **`PostToolUseFailure`** instead, with
  `error: "Exit code 2\n<stderr>"`; `PostToolUse` does not fire.
- A command run with `run_in_background` fires `PostToolUse` at once with empty stdout and `backgroundTaskId`.

So the hook (`PostToolUse` only) treats "succeeded" as: the command invokes `testflight.sh upload` **and** its stdout has
the script's `UPLOAD OK:` line. The stdout check covers `upload … | tee log`, which exits 0 on a failed upload. A
backgrounded upload gets a reminder (the hook cannot see the result). Not reached by the hook: a session opened before
`.claude/settings.json` existed, and Buzz agents (they run in `~/.buzz`) — so step 11 is required by the skill itself.

## Implementation

- `.claude/settings.json` — `PostToolUse` / `Bash` → `"$CLAUDE_PROJECT_DIR"/scripts/hooks/after-testflight-upload.sh`
  (quoted: the home checkout's path has a space), timeout 10 s.
- `scripts/hooks/after-testflight-upload.sh` — a `case` filter first (no `jq` for ordinary commands); then event,
  tool, an invocation regex, background, `^UPLOAD OK:`; prints `hookSpecificOutput.additionalContext` (steps 10–11,
  the version and build from the archive name) and a one-line `systemMessage`. Exit 0 and silent on any other input,
  including malformed JSON or no `jq`.
- `scripts/release-sync-check.sh <version> <build>` — read-only; records from `origin/main`; the shipped commit only
  from the archive name `Stacked-<v>-<b>-<sha>.xcarchive` (one distinct value, or FAIL). Checks: record on main,
  "Upload succeeded", release review "Verdict: clear"; shipped commit on main (app-code drift since → WARN); release
  branch merged and pushed; release worktree clean if it still exists; home checkout on main = origin/main, clean;
  archive checkout detached at the shipped commit, no tracked changes; archive present (WARN if gone); STATE's Updated
  line (the part before "Before that") and one of the first three RESUME HERE bullets name the build; an older
  "Waiting on the user" bullet → WARN; relative links in STATE and the record; GitHub Tests and Server runs on main at
  or after the shipped commit (newest finished decides; cancelled = superseded; running → WARN; `gh` failure → FAIL).
  Env overrides for paths, `RELEASE_CHECK_NO_FETCH`, `RELEASE_CHECK_NO_CI`.
- `docs/agents/release-cross-check.md` — the Fable agent's settings, the rounds, the brief; `testflight-release`
  step 9 (foreground upload, what the hook sees) and new step 11; tools-paseo and tools-buzz (Mac-fable) sections;
  DEVELOPMENT → TestFlight build checklist; README layout; AGENTS.md's TestFlight line.

## Evidence

```
Verified: scripts/hooks/test-after-testflight-upload.sh — 10/10 ok, exit 0 (success → checklist naming
  release-sync-check.sh 0.2.0 22; background → reminder; silent: exit-2 PostToolUseFailure payload, failed upload piped
  through tee, unrelated command, commit message naming the command, grep printing the UPLOAD OK line, malformed and
  empty input; registered in .claude/settings.json)
Verified: end-to-end — a fresh `claude -p` session (no --settings) in a temp repo with this .claude/settings.json,
  scripts/hooks/ and a stub testflight.sh: after `STUB_FAIL=1 … upload` (exit 2) no context; after the successful
  stub upload the model quoted "after-testflight-upload hook: the TestFlight upload of Stacked 0.2.0 (22) succeeded…"
Verified: scripts/test-release-sync-check.sh — 20/20 ok, exit 0 (clean; STATE naming build 21 in Updated and in
  RESUME HERE; build 22 only after "Before that"; the Updated paragraph wrapped — build 22 on its second line passes,
  only after a wrapped "Before that" fails, also with a trailing space before the wrap; older waiting step = WARN; no upload line; no verdict; archives
  from two commits; no archive name; broken link; archive checkout on a branch / at another commit; home dirty /
  behind; release branch not merged; app drift = WARN; archive gone = WARN)
Verified: scripts/release-sync-check.sh 0.2.0 22 on the real repository — "SYNC CHECK: clean (0.2.0 (22); 1
  warning(s))" exit 0; the warning: GitHub Tests 47461619605 on 87ff4a87 still in_progress (Tests 47452264222 on
  31cae5b4 success; Server 47461619696 success). Records 19–21 parse to their shipped commits (eeebc939, 7dc623f3,
  4409b73c) and fail as expected (archive checkout at dd385f1f; STATE about build 22).
Verified: scripts/check-secrets.sh --all exit 0
Not verified: a real TestFlight upload firing the hook (next release); the hook in a Paseo-started agent session
  (same Claude Code, same project settings — expected to match the end-to-end check)
```

## Trial Fable cross-check (build 22)

Agent `08a454fa-8402-4cfd-a2cd-500d28a679aa` (Paseo, `claude/claude-fable-5-2`, mode `auto`, thinking high, this
workspace), brief from `docs/agents/release-cross-check.md` with one trial line (STATE as published on `origin/main`;
the script only on this branch). Report: [fable-crosscheck-0.2.0-build-22.md](../../release/fable-crosscheck-0.2.0-build-22.md).

### Round 1 — not clear (3 findings, all in the records; the build itself checked out)

It ran the sync check (clean), checked every SHA, the archive's Info.plist (0.2.0 (22)), the upload log time, the
fingerprints at builds 20/21/22 (Gate S), `server/` against the deploy source, every CI run ID, branches, tags,
worktrees and Paseo workspaces/agents, the What to Test note, and STATE at build 21's record commit for dropped items.
1. Ten "Cleanup (the user's go): archive the Paseo workspace …" notes in STATE read as pending; they are done (the
   sentence saying so was dropped in `880f6b81`). → Fixed: the Start here bullet says so again.
2. STATE's "Still open (Paseo)" omitted the home-checkout workspace `wks_daa99c939467928c` and its closed agent
   `f34e6028-…`, and the idle implementer `8d3e91eb-…`. → Fixed: listed in Start here.
3. README's status line said build 20 "includes everything described above", but README now describes builds 21–22.
   → Fixed: the status line names builds 21 and 22 as uploaded, not yet in a tester group.
Also fixed from its "not counted" list: scan-unknown-machine 01's "D96 (to be written)" line; build 22's record tense
for the first upload attempt; the `public-beta` "its bullet below" pointer. Left: STATE's old "Still open — 0.2.0
(18)" heading (history, already covered by the phone-facts bullet); the Unit xcresult predating the branch's first
commit (Codex's own 1433/1433 on `94f4cede` is the commit-tied evidence).

The sync check could not have caught these (they are judgement about what the text means), which is the reason for
the Fable step.

### Round 2 — not clear (1 new finding, in the script)

The three round-1 fixes confirmed. New: 4. With this branch's STATE (`RELEASE_CHECK_REF=HEAD`), the sync check failed
"STATE's Updated line does not name build 22": the paragraph now wraps and "0.2.0 (22)" is on its second line, but the
script read only the first physical line (`grep -m1 '^Updated '`), and the tests' one-line fixture hid it. → Fixed:
the script joins the paragraph from `Updated ` to the first blank line before cutting at "Before that"; tests added
for the build on the second line (passes) and for the build only after a wrapped "Before that" (fails) — 19/19.
Against this branch's records the check's only FAIL now is the home checkout behind the unmerged branch (expected
until the fast-forward).

### Round 3 — clear

Finding 4's fix confirmed: against this branch's records the Updated check passes (the one FAIL is the home checkout
behind the unmerged branch); against `origin/main` `SYNC CHECK: clean`; tests 19/19 and 10/10. Its note (not a
finding): a trailing space where the paragraph wraps after "Before" would leave two spaces and miss the cut. → Closed
anyway: the joined paragraph's runs of spaces and tabs are collapsed, with a test (20/20).

**The user saw it work once:** three rounds, four findings (three in build 22's handoff records, one in the new script),
all fixed; the last line of the report is `Verdict: clear`.

## Codex review

Reviewer: Codex `e7444683-adf5-4e51-afde-1589c7ad7ed1` (Paseo, codex/gpt-6-astra, full access, high; this workspace).

### Codex round 1 — not clear (4 × P2) — [report](../reviews/codex-review-06.md), brief [06](../reviews/codex-review-06-prompt.md)

1. **Hook missed a quoted script path** (`bash "/tmp/Health App/…/testflight.sh" upload …`). → The command is matched
   with its quotes removed; the script's path may be absolute or `~/…` (spaces allowed once unquoted) or relative
   without spaces. Tests: double-quoted with `bash`, single-quoted direct, `cd "…" &&` first, `~/…/Health\ App/…`.
2. **Hook tied any `UPLOAD OK` line and the first archive name in the output to the command** (an old log printed
   beside a failed new upload announced build 22). → Definite success only for a *single* upload command (optional
   `cd <dir> &&`, optional `bash`/`sh`, no `;` `|` `&&` `||` redirection or substitution) whose output has exactly one
   "Uploading <the command's archive>" line and ends with `UPLOAD OK:`; the build comes from the command's archive.
   A compound command that printed `UPLOAD OK` gets a conditional reminder that asserts nothing and names no build.
   Tests: old log + failed upload, two uploads, output naming another archive (conditional only); redirected output and
   `echo …testflight.sh upload…` (silent).
3. **A failing `git status` read as clean** (home, archive, a stale release-worktree entry). → `status_of` returns
   clean / changed / could not check; `git worktree list` failure and a registered-but-missing worktree FAIL; an
   unreadable HEAD or `symbolic-ref` error FAIL. Tests: corrupt index in home and archive; worktree removed without
   prune.
4. **CI runs skipped when `merge-base --is-ancestor` errored** (a run whose commit is not local let an older green run
   decide). → Exit 1 skips (older run); any other exit FAILs "its commit is not in the local repository". Tests with a
   stub `gh`: newest green; newest failure; unknown commit; running + older green (WARN, exit 0); cancelled + older
   green; no runs; `gh` failing.
Also: DEVELOPMENT's hook paragraph now names the conditional reminder and redirected output; step 9 says "as its own
foreground command with its output on screen".

Verification of the fixes: `scripts/hooks/test-after-testflight-upload.sh` 19/19 exit 0;
`scripts/test-release-sync-check.sh` 30/30 exit 0; the new cases fail against the round-1 script and hook (9 FAIL lines:
the 4 sync cases above that pass wrongly or with the wrong message, dq-bash, sq-direct and the 3 conditional cases);
`scripts/release-sync-check.sh 0.2.0 22` → `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))`; end-to-end nested
`claude -p` rerun with the new hook: nothing after the exit-2 stub, the checklist after the successful stub
("…upload of Stacked 0.2.0 (22) succeeded (Stacked-0.2.0-22-dd385f1f.xcarchive). The release is not…").

### Codex round 2 — not clear (1 × P2) — [report](../reviews/codex-review-06b.md), brief [06b](../reviews/codex-review-06b-prompt.md)

Findings 1, 3 and 4 confirmed fixed. Finding 2 only partly: removing quotes lost token boundaries, and the
absolute-path pattern swallowed a different command and a comment — `/bin/cat old.log # scripts/testflight.sh upload
…` (real shell, real captured output) still produced a definite "upload of Stacked 0.2.0 (22) succeeded".
→ Fixed at the root, as suggested: the single-upload shape is read with Python's `shlex` (posix, punctuation chars
`;&|<>()`, nothing evaluated): exactly `[cd <dir> &&] [bash|sh] <path>/testflight.sh upload <archive>`; any operator,
unquoted `#` comment (detected by tokenizing with and without commenters), `$` or backquote, unbalanced quote, or
other shape is "not single" → at most the conditional reminder. Tests (real commands run by bash, stdout captured):
the comment trick with and without a space after `#`, `echo …; cat log`, `cat log scripts/testflight.sh upload …`
→ conditional only; a quoted `#` inside the archive path → definite success; `FOO=1 scripts/testflight.sh upload` →
conditional (unsupported shape). Hook tests 25/25 exit 0; the comment trick fails against `772b496e`'s hook. Cost:
~0.17 s per upload-looking command (Python starts only past the `case` filter). End-to-end `claude -p` rerun: nothing
after the exit-2 stub; the definite checklist after the successful stub.

### Codex round 3 — clear — [report](../reviews/codex-review-06c.md), brief [06c](../reviews/codex-review-06c-prompt.md)

No new findings; round 2's P2 confirmed fixed (its reproduction with a real log and captured output now gets only the
conditional reminder; 17 independent probes; quoted-path, `cd`-first, escaped-space and quoted-`#` successes kept).
Reran: hook tests 25/25, sync-check tests 30/30, `release-sync-check.sh 0.2.0 22` clean, secrets scan clean,
`git diff --check` clean, links 106/106.

## Resolution

Merged into `main` by fast-forward (see STATE). Acceptance criteria: the hook adds the checklist only after a
successful upload, shown with recorded payloads and real commands (25 cases) and end to end in a fresh session; the
sync check reports build 22 clean and fails a stale STATE with a clear message (30 cases); the Fable brief is a file
the skill points to, and its trial against build 22 is committed (clear in round 3, after fixing three record gaps
and one script bug); the skill, tools-paseo, tools-buzz, DEVELOPMENT, README and AGENTS.md agree (Codex checked);
Codex clear in round 3.
