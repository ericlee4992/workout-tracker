# 01 — A weight nobody edited must be saved unchanged

Status: done — Codex clear in round 4 (2026-12-23); merged to `main` 2026-12-24 with [gym logging 02](../../gym-logging/issues/02-grey-prefill.md); in TestFlight 0.2.0 (25), uploaded 2026-12-25, Developer group only
Type: bug (app; no stored-format change expected)
Driver: Orca
Implementer: Claude; Reviewer: Codex, `term_c3c1869e-3d8e-44f6-b504-d082e1d6f4c0` (the gym-logging tickets' session).
Source: [documentation audit](../../docs-review/audit-2026-12-21.md) A7. Found by reading the code; reproduced 2026-12-23. Decisions: D23, D25, D39, D47, D52.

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

Branch `ericlee4992/gym-02-grey-prefill` (gym logging 02 is built on top of this).

**Reproduced first:** `UneditedWeightTests`, three tests from filling the box to saving, all red on the old code (62.25 → 62.2 in
History, 62.25 → 62.26 in bar mode, 61.235 cut to two decimals): `/tmp/wt-wp01-red.xcresult`, exit 65.

**The fix:** a box saves only what was typed.

- `SetBoxText` (Domain): a box's text and whether the user typed it. The live row's commits, check and unit switch read `typed`; nil
  leaves the stored value. It replaces `endsInCommit`. After a save the box shows the stored value again.
- The check used to retype both boxes, which also cleared `prefilledAt`. Completing now clears it (`WorkoutSession.toggleCompletion`),
  so a logged set's numbers are its own after an un-complete too; this also covers the Lock Screen's Done, which never cleared it.
  The unit switch clears it as well, as it did through the retyped text.
- The check is live, and "= 62.25 kg" reads, from the stored value where nothing was typed. A total lighter than its bar shows an empty
  box and stays not loggable.
- History: `HistoryEditing.SetDraft` holds the sheet's boxes, moved out of the view so the tests go the whole way. Two decimals, also
  after − / +. A weight the sheet does not show (a set now counted as bodyweight) was wiped by editing its reps; it is kept.

**Every number box that a stored value fills:**

| Box | Finding |
|---|---|
| Live set row; History's Edit Set | the bug; fixed |
| Planned cardio distance (template editor) | default format cuts to three decimals; now shows every digit |
| `CardioPlanEditor` | cuts to three decimals, but no screen uses it; unchanged |
| Goal setup's weight | its own text written back would have become the answer in the shown unit; ignored now |
| Body weight, food amounts, scan entry, Today's food | already keep an untouched value (`EditableNumber`) |
| Personal details and goals (`NumberEditorSheet`, `HeightFields`), cardio distance | already save only a changed text, or show full precision |
| Ask AI's height and weight | whole numbers, and a field writing its own text back counted as an answer; ignored now |
| Template targets, reps, max heart rate, training profile | whole numbers or staged text; no rounding |
| Bar picker's custom bar | "Use this bar" untouched used the rounded number; exact now |

Tests changed on purpose: `PreviousPerformanceTests.onlyAnEditedFieldIsCommitted` and `aRoundedFieldLeftAloneKeepsTheExactWeight` (the
rule is `SetBoxText`'s now), `SetLoggingTests` and `CardFoldsTests` (the new parameters).

### Codex round 1 — not clear (7 findings), [report](../reviews/codex-review-01.md)

1. **P1 another bar picked with the keyboard up lost the number just typed** → the card saves the row being typed in first, on the bar,
   unit and machine it was typed for (`SetTyping`), before the bar picker, the equipment sheet or a preset; if that save fails nothing
   opens or changes. UI test `BarbellUITests.testAnotherBarPickedWhileTypingKeepsTheTotal` (a lighter bar, then no bar).
2. **P2 the rounded number retyped in History was ignored** → any change of the text is an edit (`theRoundedNumberTypedInHistoryIsAnEdit`).
3. **P2 "Use this bar" again on a 20.005 kg bar made it 20.01 and dropped the set's weight** → `CustomBarDraft` keeps the exact bar until
   the text changes (`aCustomBarUsedAgainKeepsItsExactWeight`, no plates and plates).
4. **P2 the check live on what the store refuses** → the total is judged, bar included, whatever the load type; a refused check saves
   nothing (`aTotalLighterThanItsBarIsNotLoggable`, `aRefusedCheckChangesNothing`).
5. **P3 History's Save live on "-1", "nan", "inf"** → the live row's parser (`historysSaveIsDeadOnWhatIsNoWeight`).
6. **P3 a reps-only edit recomputed the normalization** → value, unit and kg move only when the value or unit did
   (`historysEditorLeavesAnUneditedNormalizationAlone`).
7. **P3 planned distances cut at 15 decimals** → `PlannedDistanceField` on `ExactNumberText`: every digit, comma or point, half-typed text
   left alone (`aPlannedDistanceIsShownWithEveryDigit`, `aPlannedDistanceFollowsTheNumbersTyped`).

Also from its notes: Ask AI's height and weight fields ignore their own text written back (`changesOnly`,
`aFieldWritingItsTextBackIsNoAnswer`); the History test now saves and reads from a fresh context; the typed-plates test no longer assumes
a decimal point.

### Codex round 2 — not clear (2 findings), [report](../reviews/codex-review-01b.md)

1. **P2 Save with the keyboard up could store a distance the box no longer showed** → the template editor's draft holds the text itself
   (`PlannedCardioDraft`): emptied is no distance target, half-typed text keeps Save off, and what is stored is what the box reads
   (`aCardioTargetIsSavedAsItsBoxReads`; UI `testADistanceTargetIsSavedAsTypedWithTheKeyboardUp`). `PlannedDistanceField` is gone;
   `CardioPlanEditor`, which no screen uses, is back as it was on `main`.
2. **P2 a failed save was forgotten once focus moved** → a failed save puts that set's own values back and leaves other pending edits
   (`WorkoutSession.saveValues`); the number stays in its box, the card says "Couldn't Save", and the bar,
   equipment, preset and fold wait until it is saved (`SetTyping`; its first form was simplified in round 3). Tests: `aFailedSaveHoldsTheTypedNumberUntilItIsSaved`
   (blur, a second row, a blocked change, the retry), `aRowThatIsGoneHoldsNothingBack`,
   `aFailedUnitSwitchOrRepsLeaveTheSetAsItWas`. The alert itself is not covered by a UI test: the app has no way to make a save fail.

### Codex round 3 — not clear (4 findings), [report](../reviews/codex-review-01c.md)

All four were in the recovery added in round 2 (Try Again, Discard Change, a delayed retry). It is simpler now instead: a failed save is
told with OK, the number stays in its box, and the next action tries again.

1. **P1 Try Again could keep the number but lose the kg/lb switch** → the typed number and the unit are one save
   (`toggleUnit(of:typed:)`); a failed switch keeps neither (`aUnitSwitchSavesTheTypedNumberWithIt`).
2. **P2 Discard and the delayed retry touched another row** → both are gone.
3. **P2 Discard left the set marked as edited** → gone with Discard; a failed unit switch no longer marks the set either.
4. **P2 a failure inside the check trapped or was silent** → the same message, and the row waits like any other; the rest and the fold run
   only after a saved completion (`aFailedCheckCompletesNothingAndCanBeRepeated`, both failure points). Repeating is the user's own tap.

### Codex round 4 — clear, [report](../reviews/codex-review-01d.md)

No new findings. Its one note, a comment that said more than the code does (`LiveSetRow.reportFailure`), is corrected.

### Evidence

```
Verified: Unit plan, whole, in two halves at once (WT-Floodlight, WT-iPhone27) — 825/825 and 790/790 = 1615/1615, exit 0 and 0,
          /tmp/wt-wp01f-unit-A.xcresult, -B.xcresult
          BarbellUITests, LivePrefillUITests, HistoryEditingUITests 7/7; FloodlightWorkoutTabUITests 11/11 — exit 0 and 0,
          /tmp/wt-wp01f-ui-1.xcresult, -2
Not verified: on the phone; the "Couldn't Save" alert on screen (nothing in the app can make a save fail); the rest of the Workout
          plan (runs with gym logging 02, which rebuilds the same row)
Known flaky: none seen
```
