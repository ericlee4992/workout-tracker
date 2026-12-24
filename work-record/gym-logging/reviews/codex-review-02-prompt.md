# Codex review — gym logging 02, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/gym-logging`. Branch `ericlee4992/gym-02-grey-prefill`.
**Diff range: `f7887b84..HEAD`** (the tip named in the message that sent you here). `f7887b84` is weight precision 01, which you cleared. No
stored-format change. **The numbers in grey are what the check logs without anyone typing them: a wrong one logged, or a typed one lost
or shown as a suggestion, is the worst outcome. Look hardest there.**

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket `work-record/gym-logging/issues/02-grey-prefill.md`, with the user's two decisions, and `docs/DECISIONS.md` **D107**; D36, D39, D40, D100.

## Review questions

1. **What is logged is what was shown.** Every path to a completed set: the check, Done on the Lock Screen, D100's filled cards; all grey,
   one typed, bar mode, rounded figures. Does anything read a grey prompt back or save it?
2. **Which boxes are grey** (`Domain/SetSuggestion.swift`, `LiveSetRow.showStoredValues`, `CardFolds.ownBoxes`). Typed, emptied, unit switched, bar
   changed, machine or preset changed, logged, un-completed, corrected; and rows rebuilt by a fold, minimise or relaunch. Can the user's own
   number show grey beyond the limit D107 states? Can a suggestion pass as typed and so block a later prefill or a D36 clear?
3. **Typing in flight.** A box with typed, unsaved text while the row refreshes (prefill, bar, preset, completion from the Lock Screen), and after a
   failed save: is the text kept, or dropped only where that is right?
4. **Screens.** `work-record/gym-logging/captures/02/final-*.png`; the grey is the user's choice, under 4.5:1. Labels and values for VoiceOver.
5. **Tests.** Would each new or changed test fail without its change? Does any UI test that means "typed" still pass on a grey number?
   `-uiTestKeepStore` must do nothing without `-uiTestReset`.
6. **Claims.** D107, SPEC, README and its picture, both tickets, `deferred-work.md` (the weight-precision row is gone).

## What to run

Per AGENTS.md: build; the affected unit tests (`SetSuggestionTests`, `UneditedWeightTests`, `CardFoldsTests`, `PreviousPerformanceTests`,
`WorkoutActivityContentTests`, `SetLoggingTests`, and any you judge affected); the UI classes `GreyPrefillUITests`, `FoldCardUITests`,
`LivePrefillUITests`, `BarbellUITests`. Use **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-gym02-codex`; at most
two UI workers. The author runs nothing heavy meanwhile. Then inspect the author's results (paths in the ticket's *Evidence*).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, OpenAI calls or desktop control.

## Report

Write `work-record/gym-logging/reviews/codex-review-02.md`: numbered findings with severity P0–P3, file:line, the failure scenario and a
suggested fix; what you ran, with counts and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
