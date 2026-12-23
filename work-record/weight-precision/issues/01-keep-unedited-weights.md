# 01 — A weight nobody edited must be saved unchanged

Status: ready-for-agent — built first in [gym logging 02](../../gym-logging/issues/02-grey-prefill.md)'s session
Type: bug (app; no stored-format change expected)
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Source: [documentation audit](../../docs-review/audit-2026-12-21.md) A7. Found by reading the code, **not reproduced yet**. Decisions: D23, D25, D39, D47, D52.

## The problem

A text box shows a rounded number, and saving stores what the box shows. So a weight changes although the user did not touch it, against
AGENTS.md ("never silently rewrite entered units or values").

1. **History's set editor:** `EditLoggedSetSheet.swift` fills the box with `Format.weight` (one decimal, `SharedEnums.swift`). Changing only the
   reps of a 62.25 kg set also saves 62.2.
2. **Bar mode in a workout:** 62.25 kg on a 20 kg bar is 21.125 a side, shown as 21.13; the check saves 62.26 in total
   (`LiveSetRow.toggleCompletion` → `commitPerSide`).
3. **A plain weight with more than two decimals** in a workout is cut to two by the check.

## Acceptance

- Each case first reproduced by a failing unit test that goes the whole way, from filling the box to saving, with the box untouched.
- Completing a set or saving an edit without touching the weight leaves `weightValue`, `weightUnit` and `normalizedKg` exactly as they were.
- A weight the user does type is stored as typed; changing the unit or the bar still behaves as D39 and D40 say.
- Look for the same pattern wherever a stored number fills a text box (template targets, body weight, food amounts); list what was checked.
- History's box shows two decimals, as the rest of the app does (D25).

## Progress
