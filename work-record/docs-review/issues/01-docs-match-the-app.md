# 01 — The docs match the app again

Status: in review
Type: task (documentation and agent tooling; no app or server code)
Driver: Orca
Implementer: Claude (Opus 5.5); Reviewer: Codex.
Worktree: `~/orca/workspaces/Health App/docs-consistency`, branch `ericlee4992/docs-consistency` off `main` `673abc6d`.

## The user's request (2026-12-20)

"First, lets make sure and check that everything is up to date and consistent with the current state of the app", before a
list of app updates. After the report, the user answered: delete the five overdue database copies (**yes**); the phone
is **on build 23**; **work in Orca from now**; fix the docs as one ticket (**"Do that"**).

## What the check found, and what was done

| Found | Done |
|---|---|
| Five server database exports kept past the 30 days the privacy policy promises (8–36 days late) | Deleted on the user's go, each listed first; nothing else in `~/WorkoutTracker-Backups` touched. STATE → Server now holds delete-by dates |
| TestFlight feedback of 2026-12-03 in no record | [Tester feedback 06](../../tester-feedback/issues/06-why-new-best.md), needs-triage |
| STATE: 807 lines, with sections contradicting each other (phone on 0.1.0 (8), CI always failing, next build 9) | Archived byte for byte, rewritten as a short handoff; every open item moved to [deferred work](../../deferred-work.md) |
| SPEC: the Floodlight look, export 9 and 37 columns, "no backend", no nutrition, no tab structure | Brought to the code: Soft, export 18 and 51 columns, the server, App structure, Nutrition, the data model |
| README: export v12–v14, build status, folder list | Corrected |
| Agent tooling: Paseo | Orca active; Paseo kept, inactive; Buzz's guide carries a note that its Paseo steps need the Orca equivalent. Codex's model now comes from the user's `~/.codex/config.toml` (`gpt-6.3-astra` on 2026-12-20), not the pinned `gpt-6.2-astra` |
| Eight tickets and the nutrition spec with a stale `Status:` | Corrected, each from evidence in the ticket or Git |
| DEVELOPMENT: the removed `llm_reader.py`, free-account profiles as current | Corrected |
| **No iOS Simulator runtime on this Mac** (Xcode updated to 27.3 on 2026-12-16) | Recorded in STATE and DEVELOPMENT. **Not fixed:** the download needs the user's go |

## Not changed

- The app and server code. DECISIONS: its newer entries (D52–D98) were read as the
  source for SPEC and needed no change; the older ones were not re-checked.
- Older tickets' `Driver: Paseo` lines, workspace IDs and Orca terminal IDs: history.

## Evidence
```
Verified: xcodebuild build (iphonesimulator, Debug) on main 673abc6d with Xcode 27.3 — BUILD SUCCEEDED, exit 0
Verified: scripts/release-sync-check.sh 0.2.0 23 before the change — clean, 1 warning (the /tmp archive is gone)
Verified: GitHub Tests 47545391931 and Server 47545391773 on 673abc6d — success
Verified: the archived STATE is byte-identical to main's (cmp)
Verified: relative links and heading anchors in every changed Markdown file resolve (script)
Not verified: anything needing a simulator (no runtime); App Store Connect's groups; Paseo's workspaces (not running)
Known flaky: none seen (no tests run; docs only)
```
