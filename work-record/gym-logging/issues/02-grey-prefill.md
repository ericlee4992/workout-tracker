# 02 — Last time's numbers in grey: type over them, or just log

Status: ready-for-agent
Type: feature
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [gym logging](../spec.md) (request 1). Decisions: D1, D11, D36, D39, D40, D100.
First, in the same session: [weights saved unchanged](../../weight-precision/issues/01-keep-unedited-weights.md) — "an untouched value is
never re-read from its text" is what this ticket needs too.

## The problem

Last time's weight and reps are put in the boxes as real text. To log anything else the user must delete it first.

## What changes

- A value the user did not type (last time's, or the one Add Set carries from the set just logged) shows **in grey**, as a suggestion.
- Tapping the box and typing **replaces** it; nothing to delete. The other box keeps its grey value.
- The check is live while the boxes are grey, and logs exactly the suggested values. Changing only the weight logs the typed weight
  with the grey reps. Once logged, the numbers look like any logged set.
- Tapping a box and leaving it without typing changes nothing: still grey, still a suggestion.

## Care

- **Keep the suggestion in the model** (`prefilledAt`); this is a change to the row, not to prefill. The Lock Screen's Done and D100's
  fill of folded cards log from the stored draft.
- Paths in `LiveSetRow` that would now wipe it, because they read the box's text: `commitWeight` / `commitReps` through `endsInCommit`
  (empty text ≠ stored value → saves nil), `toggleCompletion` (commits both texts), `canComplete`, `totalCaption`, `toggleUnit`.
- `prefilledAt` is one mark for the whole set, and any commit clears it. A typed weight beside untouched reps must still show the
  reps grey, also after a fold, minimise or relaunch rebuilds the row; work out what the row can know without a stored-format change.
- **Typed, then deleted to empty:** cleared (the check goes dead, D100's "cleared") or back to the grey value? Show the user both.
- Bar mode: the grey number is the plates on one side, and "= 135 lb" still reads the total.
- A completed set tapped to correct it, and un-completing a set: real values, not suggestions.
- Grey must be readable in light, dark and AccessibilityL, and differ from the empty "–". VoiceOver says it is last time's value.
- History's editor and template targets are not part of this.

## Done when

- The user has seen real captures (grey, one typed and one grey, logged; default and AccessibilityL; light and dark) before the logic is finished.
- Unit and UI tests for each line above, including the Lock Screen's Done on a grey set. UI tests must tell a suggestion from typed
  text: check whether today's `setRow.weight` assertions can (`LivePrefillUITests`, `BarbellUITests` and others read it).
- Codex clear; merged; the decision recorded; README and STATE current.

## Progress
