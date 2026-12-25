# Gym logging 03 · Independent review, round 6

Reviewed `3c490d1c..17c3e837` on `ericlee4992/gym-03-plates-per-side` and checked the overall diff against `83766c36`. **The rejected-switch data loss from round 5 is fixed.** I found no remaining blocker for this ticket. The automatic-row issue stays with refused saves 01. I found a related alert problem under sustained write failures and a wording correction.

## Nonblocking findings

1. **P2 — Repeated cardio alerts during a sustained refusal.** `WorkoutTracker/Domain/WorkoutSession.swift:1090–1097`, `WorkoutTracker/Domain/CardioRecorder.swift:97–101,162–183,225–228`, `WorkoutTracker/Features/ActiveWorkout/ActiveWorkoutView.swift:409–415`. In a strength-only workout with device sensors disabled, I made the test store read-only for ten seconds starting at the switch's save. After “Couldn't Save” I dismissed **three** “Cardio could not be saved” alerts about two seconds apart. No cardio was running. The restored fields can leave SwiftData's `hasChanges` true. The recorder retries the shared context's pending work and attributes every failure to cardio. With the prior build's rollback the switch did not trigger this. Ordinary typing and Add Set triggered it on both builds. A read-only interval without a change and a refused type change did not.

   The switch is a new trigger for an existing shared-context reporting problem. I would track this under [refused saves 01](../../refused-saves/issues/01-a-refused-save-changes-nothing.md). The values survived and a single refusal recovered. The repeated alerts can impede other actions while writes remain unavailable. Limit the recorder's retries to its own pending work or coalesce failures for the same outage. Keep actual unsaved sensor changes retryable. Test through several timer ticks with and without cardio. Do not restore the rollback that lost the weights.

2. **P3 — The deferred automatic row can contain a loggable pair.** `work-record/gym-logging/issues/03-plates-per-side.md:213`, `WorkoutTracker/Domain/WorkoutSession.swift:774–820,1084–1089`. The ticket calls the row empty. After logging a known 60 × 10 as Total, I refused One side, restored write access, then saved notes without an intervening fetch. The second row on disk held 60 × 10, marked per side, and the stored row was loggable. An unknown source left the extra row empty. Retrying immediately could produce two drafts. Change “new empty set” to “new draft, which may carry the last logged pair” and cover that case in the deferred ticket.

   **Scope.** I compared 30 insertion cases, including both plate directions, an unknown source, Add Set and a bar pick. All preserved the existing logged row. The known pair was carried with the same stored total, and no unknown number was promoted. The same extra-row and immediate-retry behavior occurred with Add Set and bar selection. I found no additional loss or wrong total specific to the new automatic-row path. The existing risk is real, but it has a different consequence from deleting already entered weights.

## Round 5 follow-up

- **Original repro.** I repeated the migration probe on a temporary copy of the build 24 fixture with prefill timestamps removed from the two Incline drafts to represent entered 60 × 10 and 60 × 8. Refusing One side at the store and saving only the third row's reps through the same context preserved both earlier weights, both rep counts and both nil modes in a fresh container. Saving notes instead gave the same result. The failed operation needed no intervening fetch. The earlier failure now passes with the production writer.
- **Restoration.** `DraftValues` at `WorkoutSession.swift:562–596` covers all ten fields, including both bar fields, normalization, timestamp, both sources and mode. `PlateLoading.choose`, `settle`, `emptyOldSuggestion`, `emptyNumbers` and `markOwn` mutate only fields in that snapshot. The card flushes typing first, then the service saves pending changes before taking the snapshot. Restoration is synchronous, restricted to the original open row objects, and complete before returning the error. A later attempt takes a new snapshot. I found no deferred callback that could overwrite a subsequent user edit.
- **Stress cases.** I ran 288 combinations with 432 actual store refusals, including 336 after staging changes. I compared all ten fields plus membership, ID, order, type and completion in memory and through a fresh container. Both directions, old and known numbers, mixed cards, grey and cleared fields, bars left from a rack, duplicate UUIDs, failures on the pending save and on the second attempt, and edits between attempts all matched. Later writes to a sibling, the workout notes and the gym persisted correctly. A queued synthetic sensor sample also preserved the previous weights.
- **Claims.** SPEC's set description now distinguishes the temporary draft marker from the logged and exported mode. The comments on `chooseWeightEntry`, `saveWhole` and `saveNewSet` describe the relevant exceptions. The separate ticket now distinguishes Start from exact removal and records failed completion, same-context ordering and the no-fetch regression check. Its statement about the safe switch applies to existing drafts, with the automatic row covered separately by item 2. The prior correction matrix also passed all 72 cases. I found no new schema or export change.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym03-codex`. I checked exit files, logs and xcresult summaries. Bundle names expand to `/tmp/wt-gym03f-codex-<name>.xcresult`. No skips.

| Independent check | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, both whitespace checks, test-plan consistency | Passed | 0 each | — |
| Build for testing | 0 errors, 15 warnings | 0 | `build` |
| Selected unit tests, 60 suites | 749/749 | 0 | `unit` |
| PlatesPerSideUITests | 10/10 | 0 | `ui` |
| Existing-row refusal, later edit | 2/2 | 0 | `reject_final` |
| Refusal with a queued synthetic heartbeat | 2/2 | 0 | `sensor` |
| All logged, first run with ongoing refusals | 1/2, interrupted by repeating alerts | 65 | `autoadd` |
| All logged, exactly one refusal | 2/2 | 0 | `autoonce` |
| Sustained refusal, unknown weight and idle control | 1/2 current, 2/2 previous | 65, 0 | `alerts`, `prior` |
| Sustained refusal, Add Set, known weight, type and typing | 1/4 current, 2/4 previous | 65, 65 | `compare`, `compprior` |

The supplemental UI tests used the production workout screen in temporary hosts. I terminated the first automatic-row host when repeated alerts prevented normal interaction. The invalidated field in that run was not evidence of weight loss. I then bounded the read-only interval and compared the same tests using the retained `3c490d1c` app module. The contrast tests explicitly fail on unexpected cardio alerts. The eight diagnostic runners exited 0. Their observations are in `/tmp/wt-gym03f-codex-{cases,automatic,migratedtap,tap,isolated,yield,fetch,matrix}.log`. I removed the temporary hosts.

**Author evidence inspected.** `/tmp/wt-gym03-u12-{A,B}.xcresult` passed 825/825 and 878/878, 1,703 distinct tests. `/tmp/wt-gym03-ui8-{1,2}.xcresult` passed 10/10 and 5/5. All four logs show success and the ticket reports exit 0 each. Separate numeric author statuses were unavailable. [GitHub run 51702341789](https://github.com/ericlee4992/workout-tracker/actions/runs/51702341789) completed successfully at `17c3e837` with 1,703/1,703 tests passing.

**Not verified** on a physical phone or with real sensors. No flaky project test observed locally. The broader store-refusal work remains open.

Verdict: clear
