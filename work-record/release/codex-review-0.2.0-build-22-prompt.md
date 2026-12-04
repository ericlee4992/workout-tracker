# Codex release review — Stacked 0.2.0 (22)

You are the independent reviewer (T6) for a TestFlight release. Repository `/Users/ericlee06/.paseo/worktrees/1qmeipq9/simple-unknown-machine`,
branch `ericlee4992/release-0.2.0-22` at the sha in the message, off `main` `2e176ec4`. The last build, 0.2.0 (21), came
from `4409b73c`. Read: `.claude/skills/testflight-release/SKILL.md` (step 6), the record
`work-record/release/0.2.0-build-22.md`, the previous record `0.2.0-build-21.md`, STATE's phone facts.

Check:
1. The build number: `CURRENT_PROJECT_VERSION` 22 and `MARKETING_VERSION` 0.2.0 in every target and setting; app and
   widget agree once built.
2. The release branch diff from `2e176ec4` is only the build number and release records.
3. The record against `git diff 4409b73c..2e176ec4` (app, widget, watch, Config, server): every app change belongs to
   scan-unknown-machine 01 (Codex clear, `work-record/scan-unknown-machine/codex-review-01b.md`).
4. Stored format and Gate S: the fingerprint change `802d4257…` → `a9e75644…`, the phone on build 20 → Gate S yes;
   nothing in the build rewrites stored rows or preferences on first launch beyond N1's safety copy.
5. Server: the `server/` change is the one deployed (version `48018d36…`; you may `curl -s https://stacked-server.stacked-server.workers.dev/v1/health`, read-only) — do not deploy.
6. The What to Test note and "no What's New" — nothing the code doesn't do.

Run: build (WT-Redesign-2 `EB4328A1-87BD-4850-A3B2-A6E604701F1C`, `-derivedDataPath /tmp/wt-r22-codex` — rebuild; the
old `/tmp/wt-scan-unknown-codex` holds a fault-injection binary) and the **Unit** plan; `git diff --check`.
Rules: modify nothing but your report; no phone, Apple account, backups, deploys, uploads or desktop control.
Report: `work-record/release/codex-review-0.2.0-build-22.md`, numbered findings (P0–P3, file:line, scenario, fix),
what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`.
