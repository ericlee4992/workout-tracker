# 05 — Crash after completing a set (TestFlight crash report, build 10)

Status: **ready** — investigation first; a fix only after the findings are reported to the user.
Type: research
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/set-complete-crash` (Paseo workspace `wks_dfb3503463a391fa`), branch
`ericlee4992/set-complete-crash` off `origin/main` `2c9024f2`.

## The report (TestFlight crash feedback, build 10, 2026-11-12 02:07 EST, the user's own phone, iOS 27.0)

> After pressing set complete for an exercise, app crashed

Full crash log (git-ignored local copy): `build/captures/tf05/testflight-crash-build10.ips`. The crashing thread:

```
0  libswiftCore   _assertionFailure(_:_:file:line:flags:)
1  SwiftData      _KKMDBackingData.getValue<A>(forKey:)
3  SwiftData      PersistentModel.getValue<A>(forKey:)
4  WorkoutTracker ExerciseEntry.plannedRepsBySet.getter
5  WorkoutTracker closure #1 in ExerciseEntryCard.body.getter (ExerciseEntryCard.swift:48)
```

EXC_BREAKPOINT in SwiftData's backing-data getter: typically a model read after it was deleted, or after its context
was reset/rolled back (a stale `ExerciseEntry` still drawn by `ExerciseEntryCard`).

## Questions

1. What did "complete set" do in build 10 (find its commit: `work-record/release/` records each build's `main` SHA)
   that could delete, replace or roll back an `ExerciseEntry` while its card is on screen? Candidates to check: a
   rollback after a failed save, an entry replaced/merged on completion, the Lock Screen / Live Activity "Done" path,
   superset or drop-set handling, an undo.
2. Is it still possible on today's `main`? Compare the path between build 10 and `main`; try to reproduce on the
   simulator (`scripts/sim-ui.sh`, DEVELOPMENT → Simulator screen control) and/or with a unit test that deletes or
   rolls back an entry while a card reads it.
3. Is there a guard pattern the app already uses elsewhere for deleted models (e.g. `isDeleted`/`modelContext == nil`
   checks, identity-keyed `ForEach`)? Prefer the existing pattern.

## Output

Append findings under `## Findings` with evidence (file:line on both commits, the repro steps or test, and its
result). If the crash is still live, propose the fix (and its regression test) and stop for the user's go; if it was
already fixed, cite the fixing commit and close this ticket. Add this ticket's row to
`work-record/tester-feedback/README.md`.

## Comments
