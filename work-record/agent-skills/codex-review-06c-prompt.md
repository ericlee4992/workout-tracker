# Codex review — agent-skills 06, round 3 (fix)

Same rules, reading list and run list as [round 1's brief](codex-review-06-prompt.md). Your round-2 report:
[codex-review-06b.md](codex-review-06b.md) (1 × P2). **Diff since the reviewed commit: `772b496e..HEAD`** (the tip
named in the send line). The ticket's "Codex round 2" section has the fix and its tests.

## Finding → fix → regression test

1. **A log read with the upload in a comment was taken as the upload.** `scripts/hooks/after-testflight-upload.sh`
   no longer builds the "single upload" from unquoted text: it tokenizes the command with Python's `shlex` (posix,
   `punctuation_chars=";&|<>()"`, nothing evaluated) and accepts exactly `[cd <dir> &&] [bash|sh] <path>/testflight.sh
   upload <archive>` — the script is the executable token (by basename), then `upload`, then one argument. An unquoted
   `#` comment (tokens differ with and without `#` as a commenter), any operator token, `$` or a backquote anywhere,
   unbalanced quotes, or any other shape → not single → at most the conditional reminder (no build, no success).
   The regex on unquoted text stays only as the first "does this mention an upload" gate.
   Tests in `scripts/hooks/test-after-testflight-upload.sh`, built from **real commands run by bash with their stdout
   captured**: `/bin/cat <log> # scripts/testflight.sh upload …` (your reproduction), `cat <log> #scripts/…`,
   `echo …upload… > /dev/null; cat <log>`, `cat <log> scripts/testflight.sh upload … || true` → conditional only;
   a quoted `#` inside the archive path → definite success; `FOO=1 scripts/testflight.sh upload …` → conditional.
   The earlier quoted-path, `cd`-first and `~/…` successes are kept.

## Evidence to inspect

- Hook tests 25/25 exit 0; sync-check tests 30/30 (unchanged); the comment-trick case fails against `772b496e`'s hook.
- End-to-end nested `claude -p` rerun with this hook: nothing after an exit-2 stub upload; the definite checklist after
  the successful stub upload.

## What to run

The hook tests and your own payloads (real commands with captured output, as you did); the sync-check tests;
`scripts/check-secrets.sh --all`; `git diff --check 772b496e..HEAD`. No Xcode build.

Report: `work-record/agent-skills/codex-review-06c.md`, same format, last line exactly `Verdict: clear` or
`Verdict: not clear`.
