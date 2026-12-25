# 04 — Old numbers can still be offered on a plate-loaded machine

Status: needs-triage (nothing here is started; fix it before Friends get a build)
Type: bug (suggested numbers)
Implementer: Claude; Reviewer: Codex.
Source: Codex's release review of build 25, [round 1](../../release/codex-review-0.2.0-build-25.md) findings 1 and 2 and [round 2](../../release/codex-review-0.2.0-build-25b.md)
finding 1. Decision: D108.

## When

- **Faults 1 and 2: a workout left open across the update** — started on build 24 or older, still unfinished when build 25 or later first opens, with a plate-loaded machine.
- **Fault 1 also in a new workout:** a set logged on a machine that is not plate-loaded, its weight then emptied, the machine's category changed to Plate-loaded during the
  workout, and Add Set before or after that change.

Only open sets; logged sets do not change. The user was told of both on 2026-12-25 and chose each time to release build 25 first ("Release now, fix later"; then, told of the
new workout too, "Still release now"). Finishing or cancelling any open workout before installing 25 avoids fault 2 and the first way into fault 1. Friends go from build 20
straight to whatever they get, and nobody can check that they have no workout open.

## What happens

1. **Reps alone stay suggested.** The weight of a logged set is emptied, and Add Set copies its reps only (in the old build, or as above). `PlateLoading.isUnknown`
   (`Domain/WeightEntry.swift`) needs a weight, so the set counts as known, takes *One side*, and its 10 suggested reps stay. Typing only 35 logs 70 lb × 10. D108: nothing
   of an old set is suggested, not the reps either. The weight is what the user typed; the reps are the wrong part.
2. **A suggestion beside an edited box looks typed.** Older builds have one mark (`prefilledAt`) for both boxes and drop it when either is edited. A filled-in 60 beside reps
   changed to 9 has no mark, and one tap logs 60 lb × 9, though the 60 may have meant one side. The other way round, a filled-in 10 stays beside a typed 75. Not in a set
   begun on build 25, which stores each box's source.

## Direction (Codex's, not decided)

- 1: an unlabelled logged set with only reps is not carried by Add Set or a preset on a weighted plate-loaded card; untouched, filled-in reps alone are cleared before the card
  takes its way, also when the category changes after Add Set. Typed reps, and suggestions from sets logged on a plate-loaded machine, stay.
- 2: the stored data cannot tell a mixed set from a fully typed one. Never guess from equal numbers and never empty an unmarked pair. Either ask the user to confirm such a weight
  before it can be logged (a new step on screen: show it to the user first), or keep today's one tap and record it with the user as an exception to D108.

## Acceptance

- Unit tests on `Fixtures/Build24.store` with each draft shape: reps alone; each single box edited; both typed (nothing changes); the next card after Done on the Lock Screen;
  only a weight typed afterwards.
- The same in a new workout, the category changed before and after Add Set, with two controls whose weight was left in place.
- In a new workout, one box edited over a carried 60 × 10 before the category change: a typed 75 leaves the 10 a marked suggestion; typed 9 reps stay and the 60 goes (it does today).
- The user has decided 2. D108 says what happens.
