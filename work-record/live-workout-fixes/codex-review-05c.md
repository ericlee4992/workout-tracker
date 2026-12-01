# Live-workout 05 · Round 3 review

Reviewed `14c6c268..fd9597730e8c4a2bb902b78101f2b6a134007a49` on `ericlee4992/fold-exercise-card`. The pushed branch matched the worktree.

## Finding

1. **P3 · An earlier auto-fold can keep a later unfinished reopen exempt.** `WorkoutTracker/Domain/CardFolds.swift:48`. Finish A and log in B so A folds. Reopen A, add a draft, fold A manually, then reopen it while that draft is unfinished. Delete the draft and log another set in B. A stays open. Auto-fold previously inserted A into `settledEntryIDs` at line 97, and the unfinished reopen skips the insertion while leaving that old membership intact. The new regression starts with an empty protection set, so its A folds correctly. On an unfinished manual reopen, explicitly remove the entry from `settledEntryIDs`. Keep the existing protection when a finished card is reopened and a draft is subsequently added and deleted without another manual reopen.

## Verification of round 2 fixes

- **Failed saves.** The new preflight save runs before either field is mutated. If it fails, the function returns with the earlier edit pending. After it succeeds, the field helpers’ own synchronous `context.save()` calls establish successive save boundaries. A later rollback discards changes since the last successful save. A field already saved remains durable, and only a saved completion triggers the rest timer and auto-fold. I repeated the read-only SwiftData probe with the current helper and a minimal model. With an unrelated edit pending, the check failed, the edit survived, and the draft remained untouched. With a clean context, the first field save failed and rollback restored the draft. Both checks passed.
- **Reopening.** The production view passes the live entry to the fold logic, which checks the current set completion state. The original round 2 sequence now works for a previously unprotected card. The finding above covers a card with existing protection.
- **Cleared fields.** The committed UI test now minimizes and resumes while the Incline Chest Press card is folded. I inspected the author’s paired xcresults. Disabling edit protection restored the cleared weight to 55 and the test failed at that assertion, 0/1. Enabling it passed, 1/1.

## Independent runs

| WT-Redesign-2, iOS 27.0 | Passed | Exit |
|---|---:|---:|
| Simulator build | Yes | 0 |
| CardFoldsTests, WorkoutActivityContentTests, DeletedEntryCardTests at the reviewed commit | 54/54 | 0 |
| FoldCardUITests, CoreLoopUITests, FloodlightLiveUITests, LivePrefillUITests, BarbellUITests at the reviewed commit, two workers | 42/42 | 0 |
| CardFoldsTests with one temporary regression added, production fold logic | 17/18 | 65 |
| Same tests with `else { settledEntryIDs.remove(entryID) }` on unfinished reopen | 18/18 | 0 |

The extra SwiftData regression ran two event sequences. Both failed on the production logic and passed with the one-line change. The first used the manual sequence in the finding. The second never reopened a finished card. It used the bar-picker operation after auto-fold, which adds a draft when all sets are complete (`WorkoutSession.swift:695`). The first manual reopen therefore happened while A was unfinished. That case isolates the stale auto-fold marker from any earlier user request to keep a finished card open. I exercised the model operations on the simulator. The temporary compiler overlays and xcresults are in `/tmp/lw05-r3-1796088322562`.

I also inspected the author’s full Unit result (1,388/1,388), focused UI result (41/42) and isolated rerun (1/1). The author’s single failure occurred at the Train → Gyms navigation assertion. All 42 passed in my independent run.

Verdict: not clear
