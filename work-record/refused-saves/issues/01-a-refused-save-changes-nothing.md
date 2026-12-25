# 01 — A save the store refuses must change nothing later

Status: needs-triage (the user decides when; nothing here is started)
Type: bug (data safety)
Implementer: Claude; Reviewer: Codex.
Source: Codex's rounds 3 and 4 of [gym logging 03](../../gym-logging/issues/03-plates-per-side.md): [03c](../../gym-logging/reviews/codex-review-03c.md) finding 1,
[03d](../../gym-logging/reviews/codex-review-03d.md) findings 1, 2 and 4. Older than that ticket, and app-wide.

## What happens

Only when the phone refuses to write the app's data. Codex made the store read-only for one save, wrote again, and read the store with another reader:

1. **Finish.** `WorkoutSession.finish` and `startWorkout` / `resumableWorkout` (a workout replaced or left over) stage the finish and save. Refused, the finish, the removed drafts
   and heart-rate checkpoint, and an ended cardio segment stay pending, and a later save through the same context can write all or part of them. The screen goes on as if nothing was saved.
2. **New rows.** A refused new workout stays inserted: `startWorkout` saves directly and cleans nothing up. Add Set, and the automatic set of a bar or of One side / Total with
   every set logged, do take their row back (`saveNewSet`), and it can still appear after a later save,
   with the last logged weight and reps in it when those were known; tapping again at once can make two.
3. **`ModelContext.saveWhole`** (gym logging 02): the same for an uncheck, a set type, a deletion or a bar; also a refused check, whose callers roll back. `rollback()` restores what SwiftData shows, but Core Data
   under it can keep the change. Its tests, and `saveNewSet`'s, throw *before* the store is asked, which is why they pass.
   It depends on the order of operations: a fetch in the same context before the later save hid it.
   Values put back one by one instead of rolled back are safe: typing, and since gym logging 03 the One side / Total switch (`aSwitchTheStoreRefusesIsNeverWritten`,
   whose `saveRefusedByTheStore` is the way to test this).
4. **After a refused Finish** the heart rate, the cardio recording and the alarm stay stopped, though the workout is still running.
5. **Repeated alerts** (codex-review-03f #1): while the store keeps refusing, the cardio recorder retries whatever is pending in the shared context every two seconds and shows "Cardio could not be saved",
   also with no cardio running. After typing, Add Set or the One side / Total switch. Do not fix it with a `rollback()` in the switch: that lost the weights.
6. By reading only, not reproduced: Cancel Workout, and a template's update at Finish (`TemplateDriftService.apply`).

## Tried and taken back

Gym logging 03, round 3 (`38b1e025`) put Finish through `saveWhole` and kept the screen open with "Couldn’t Finish". It held for a save that throws early, not for a store that
refuses (1), and left the open screen without its recording (4).

## Direction (Codex's, not decided)

Save pending edits and the rest first, then make the change in a separate context on the stored workout, and refresh the screen's context only after it succeeded. The rule against
`rollback()` of new linked rows on iOS before 27.3 still holds.

## Acceptance

- A refusal **inside** the real save, on a store file, for each path above; then a save of something else in the same context, with no fetch in between, and a read from another container: nothing of the refused change is there.
- After a refused Finish the workout goes on recording, or the user is told that it does not; a retry works.
- One message per outage, and cardio's only when cardio is recording; its unsaved samples are still retried.
- Green on iOS 27.2 (GitHub) too.
