# 04 — A workout left unfinished across the update to build 25 can still offer old numbers

Status: needs-triage (nothing here is started; fix it before Friends get a build)
Type: bug (suggested numbers)
Implementer: Claude; Reviewer: Codex.
Source: Codex's [release review of build 25](../../release/codex-review-0.2.0-build-25.md), findings 1 and 2. Decision: D108.

## When

Only a workout started on build 24 or older and still unfinished when build 25 or later first opens, with a plate-loaded machine in it. Only its open sets;
logged sets do not change. The user was told on 2026-12-25 and chose "Release now, fix later", and finishes or cancels any open workout before installing 25.
Friends go from build 20 straight to whatever they get, and nobody can check that they have no workout open.

## What happens

1. **Reps alone stay suggested.** In the old build: the weight of a logged set is emptied, then Add Set copies its reps only. `PlateLoading.isUnknown`
   (`Domain/WeightEntry.swift`) needs a weight, so the set counts as known, takes *One side*, and its 10 suggested reps stay. Typing only 35 logs 70 lb × 10. D108: nothing
   of an old set is suggested, not the reps either.
2. **A suggestion beside an edited box looks typed.** Older builds have one mark (`prefilledAt`) for both boxes and drop it when either is edited. A filled-in 60 beside reps
   changed to 9 has no mark, and one tap logs 60 lb × 9, though the 60 may have meant one side. The other way round, a filled-in 10 stays beside a typed 75.

## Direction (Codex's, not decided)

- 1: detect untouched, filled-in reps alone on a weighted plate-loaded card before the card takes its way, and clear them; entered reps stay. Not carried by Add Set or a preset.
- 2: the stored data cannot tell a mixed set from a fully typed one. Never guess from equal numbers and never empty an unmarked pair. Either ask the user to confirm such a weight
  before it can be logged (a new step on screen: show it to the user first), or keep today's one tap and record it with the user as an exception to D108.

## Acceptance

- Unit tests on `Fixtures/Build24.store` with each draft shape: reps alone; each single box edited; both typed (nothing changes); the next card after Done on the Lock Screen;
  only a weight typed afterwards.
- The user has decided 2. D108 says what happens.
