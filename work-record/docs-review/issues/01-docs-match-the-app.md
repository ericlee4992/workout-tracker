# 01 — The docs match the app again

Status: **done 2026-12-20** — Codex (`gpt-6.3-astra`, one Orca session) clear in round 3; merged into `main`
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
| TestFlight feedback of 2026-12-03 (`ABR6HX62XGwQF_e79lKz4_s`, "why does it say new best here") in no record | Filed, then **dropped on the user's word** (2026-12-20: "forget about the 'new best' feedback"). It stays in App Store Connect's list; do not file it again |
| STATE: 807 lines, with sections contradicting each other (phone on 0.1.0 (8), CI always failing, next build 9) | Archived byte for byte, rewritten as a short handoff; every open item moved to [deferred work](../../deferred-work.md) |
| SPEC: the Floodlight look, export 9 and 37 columns, "no backend", no nutrition, no tab structure | Brought to the code: Soft, export 18 and 51 columns, the server, App structure, Nutrition, the data model |
| README: export v12–v14, build status, folder list | Corrected |
| Agent tooling: Paseo | Orca active; Paseo kept, inactive; Buzz's guide moved to Orca's steps (untried). Codex's model now comes from the user's `~/.codex/config.toml` (`gpt-6.3-astra` on 2026-12-20), not the pinned `gpt-6.2-astra`. The two finished Paseo worktrees removed on the user's go, branches kept |
| Eight tickets and the nutrition spec with a stale `Status:` | Corrected, each from evidence in the ticket or Git |
| DEVELOPMENT: guidance for an old experiment's `llm_reader.py` (the script stays in `work-record/scanner-accuracy/tools/`), free-account profiles as current | Guidance removed; profiles corrected |
| **No iOS Simulator runtime on this Mac** (Xcode updated to 27.3 on 2026-12-16) | iOS 27.3 installed on the user's go; the five WT simulators upgraded in place, IDs unchanged |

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
Verified: Unit plan on main 673abc6d, Xcode 27.3, WT-Floodlight (iOS 27.3) — 1436/1436, exit 0,
  /tmp/wt-unit-2026-12-20.xcresult (an environment check after the runtime install; this ticket changes no code)
Not verified: UI tests on iOS 27.3; App Store Connect's groups; Paseo's workspaces (not running); Buzz's Orca steps
Known flaky: none seen
```

### Codex round 1 — not clear (8 P2, 2 P3)

[Report](../reviews/codex-review-01.md) on `8104837e`. All accepted and fixed:

1. Export: CSV described as a ledger, JSON as the fuller file with what it leaves out; formats point to the code.
2. Safety copy: an attempt, with "continue without"; two kept, the latest offered.
3. Goals: the entered-weight rule scoped to the setup and the server; Recalculate uses either source; SPEC wins over the
   older beta spec, with what changed named.
4. Barcodes: a food already on the phone opens offline; then the server's cache and source order.
5. The feedback ticket's misleading example: the ticket is dropped (the user).
6. Dropped items restored in deferred work and STATE: API-key upload, the hook, `feedback.mjs`, the Gate S wizard, backup
   history, device checks, flakes, guide notes, exercise media's open choices, the minimised heart-rate gap. The home-screen
   widget check is retired: the widget target has only the Live Activity.
7. Buzz's guide rewritten to Orca's steps; Orca paths quoted, the message argument added, the handoff exception removed,
   removal from another checkout.
8. The worktree clean-up is done, so STATE says so; the unmerged-branch sentence allows an active branch.
9. SPEC: which entry values are editable, Google's font, `MachineExerciseLink`'s fields.
10. The reorder test and scanner 06 retired as history; `llm_reader.py` described correctly.

Also fixed, from its notes: templates' planned rest, and the two user-made snapshot changes beside D51.

### Codex round 2 — not clear (4 P2, 2 P3)

[Report](../reviews/codex-review-01b.md) on `c2616112`; round 1's other findings closed. All six accepted and fixed:

1. SPEC's Technical direction now has the same barcode rule as Nutrition (a known code opens offline after sign-in).
2. The model correction applied to past workouts (D10) is named among the user's own snapshot changes.
3. Codex's permission prompts go to the user, as Orca's guide requires (tools-orca, tools-buzz, `review-round`).
4. STATE calls the October copy what it is: the app's container, the latest with a recorded place.
5. The entry editor's fields are scoped to ordinary entries; photo and description entries are edited by item.
6. A Buzz task creates its worktree without starting an Orca agent; Orca's workspace Sleep moved to the tooling list.

Also added to tools-orca: what happened when round 2's message notice arrived cut off.

### Codex round 3 — clear

[Report](../reviews/codex-review-01c.md) on `cfdb2be9`: all six round 2 findings closed, none open. Docs only, so no test rerun; it
inspected the Unit result above. Merged into `main` with `--ff-only`; branch `ericlee4992/docs-consistency` kept.
