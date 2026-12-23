# Codex review — gym logging 01, round 2

Same rules, simulator and report format as `work-record/gym-logging/reviews/codex-review-01-prompt.md`; derived data
`/tmp/wt-gym01-codex`. Your round 1 report: `codex-review-01.md`. **Diff since the reviewed commit: `40d45d4f..HEAD`** (the tip named in the
message that sent you here). The ticket's *Codex round 1* section lists each finding, its fix and its test.

Check in particular:

1. **Finding 1.** `cardToOpen` compares rows; `sharedIDs` counts every live row with the id, deleted machines and other gyms included, at
   sending (`Request.make(from:sharedIDs:)`) and when the answer arrives (`outcome`). Any other place in the scan's path that still
   picks a machine, card or exercise by id alone?
2. **Finding 2.** `MachineCreation.create(…, gymRow:)` compares persistent identifiers across two contexts. Is that safe for a gym saved a
   moment ago? Both callers pass it (`IdentifyEquipmentSheet.commit`, `NewMachineForm.add`).
3. **Finding 3.** `MachineDraft.filling(from:openedWith:)`. Own decision to judge: an answer only a search filled in is the scan's to improve.
   Outside a workout the scan still wins over the form, as before this ticket (the ticket keeps those places unchanged).
4. **Finding 5.** `SecondaryButtonStyle` now has a 44 pt floor app-wide. Anything that lays itself out against its old height?
5. **Findings 4, 6, 7** and the claims in D106, SPEC, README, STATE and `measure-06.md`.

**Runs due:** build, the affected unit tests, and `MachineRecognitionUITests` (UI behaviour and UI tests changed); the server did not
change, so inspect its earlier result. Do the reading first and **build and test nothing until `/tmp/gym01/workout-r2.status` exists**: the
author's scope run is using the Mac. Then inspect its results (`/tmp/gym01/{unit,gyms,workout}-r2.xcresult`).

Write `work-record/gym-logging/reviews/codex-review-01b.md`, ending with exactly `Verdict: clear` or `Verdict: not clear`.
