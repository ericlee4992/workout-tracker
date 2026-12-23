# Measuring machine recognition (ticket 06, D104)

**Not a gate any more (D106, 2026-12-23):** the user turned recognition on without this measurement; their gym check stands
in for it. The tool still works, for tightening the rule if the gym check finds wrong or too many unsure matches.

The bar (the ticket's): **zero wrong automatic matches** on the user's own photos; more "not sure" is the acceptable cost. Nothing here has been
measured yet — no accuracy is claimed until `report.md` exists for real photos.

## 1. The photos (the user)

- About ten machines the gym already has in the app, **two photos each from different angles**, as you would scan them
  (standing at the machine, the phone upright). Add three or four machines the app does **not** have (for "new").
- Include the hard cases: two machines of the same maker, a cable station, one with no readable label.
- Put them in a folder **outside the repository**, e.g. `~/WorkoutTracker-Measure/2026-12-xx/` (they may show people).
  The app cuts a camera photo to what the screen showed (D99); a full photo from the Camera app has a little more at the
  sides — close enough, but say so in the results.

## 2. The machine list (a copy of the app's data)

On the Mac, with the phone connected (DEVELOPMENT → Container backup):

```bash
xcrun devicectl device copy from --device <id> --domain-type appDataContainer \
  --domain-identifier com.ericlee4992.workouttracker --source / --destination ~/WorkoutTracker-Measure/container
```

The store is `container/Library/Application Support/default.store` (with `-wal` and `-shm`). The tool opens a copy of
it; the original is never changed.

## 3. A local server with the developer's key

As in the AI live check (`~/.config/workouttracker/openai.env` into the git-ignored `server/.dev.vars` with a random
`TOKEN_ENC_KEY`; `npx wrangler d1 migrations apply stacked --local`; insert a local account and session — the token's
SHA-256 in `sessions`; `npx wrangler dev` from `server/` on this branch or `main`). **Delete `server/.dev.vars` after.**
Each photo is one scan (about one OpenAI call; the photos go to OpenAI as a scan does — `store=false`).

## 4. `measure.json` in the photo folder

```json
{ "server": "http://127.0.0.1:8787", "token": "<the local session token>",
  "store": "../container/Library/Application Support/default.store", "gym": "<the gym's name in the app>",
  "photos": [ { "file": "leg-press-1.jpg", "machine": "Leg Press" },
              { "file": "new-rower.jpg", "machine": null } ] }
```

`machine` is the machine's name exactly as the app lists it; `null` for a machine the app does not have. When two
machines share a name, give `"machineID": "<its UUID>"` instead (the tool says so and stops; the report prints each
expected machine with its id's first characters). Each reply is saved with the request, the candidates, the words the rule
used and the gym's id, so a rescore scores exactly what was decided then.

## 5. Run

```bash
scripts/prepare-test-simulator.sh
TEST_RUNNER_MEASURE_DIR=~/WorkoutTracker-Measure/2026-12-xx xcodebuild test -project WorkoutTracker.xcodeproj \
  -scheme WorkoutTracker -testPlan Unit -destination 'platform=iOS Simulator,id=9E822EF6-DC67-4958-AEA2-D53D2D36D674' \
  -only-testing:WorkoutTrackerTests/MachineRecognitionMeasurement
```

It writes `report.md` (right / **wrong** / unsure for the strict rule as built, the AI's word alone, and strict with the
AI's own text) and keeps every raw reply in `replies/`. To try another rule without asking OpenAI again, add
`"rescore": true` and run it again.

## 6. Decide

- **Wrong > 0 for the strict rule:** look at each wrong row (what was read, which machines share words) and tighten the rule, then rescore.
- **Wrong = 0:** record the counts in the ticket (not the photos). The privacy words and their deploy belong to
  [gym logging 01](../gym-logging/issues/01-turn-on-recognition.md) (D106), not to this measurement.
