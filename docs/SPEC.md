# Stacked (repository name: Workout Tracker) — Product Specification

> Source of truth for product behavior. Agent sessions (Claude Code, Codex) load context from this file, not from chat history. Changes to locked decisions are recorded in `DECISIONS.md`.

## What this is

A native iPhone workout and food logger by a solo developer, in TestFlight beta for invited testers. Training came first; food, goals and body weight joined it in 0.2.0 ([Nutrition](#nutrition)). It matches Strong-style fast logging, with two differentiators no mainstream tracker has:

> **Public beta (D60, in external TestFlight testing since October 2026):** the app is **Stacked** for invited TestFlight testers, with optional accounts (Sign in with Apple and Google), a profile with a saved training profile, AI on the developer's key through the developer's server with per-account limits, onboarding and in-app feedback; workouts stay on the phone. Contract: [public-beta spec](../work-record/public-beta/spec.md); that spec governs accounts, AI, onboarding and feedback, and this file the rest of the app. Where they differ, this file and the later decisions win (D72, D83–D85, D88): sign-in is also needed for online food lookups and the scan camera, a new install goes through the goal setup, the on-device label reader and New Model's suggestions are gone, and only Scan Machine and Ask AI for Templates ask for consent.

1. **Equipment-aware taxonomy** — the same exercise on different hardware is not comparable, so history and PRs anchor to equipment context.
2. **Honest kg/lb handling** — units chosen per set, defaulted by context, preserved as entered, never silently conflated.

Schema decisions (stable UUIDs, export fidelity, CloudKit-compatible models) keep an App Store release and sync open later.

## App structure (D68, D80)

Five tabs:

- **Today** — the week's rings (tap one to turn Today into that day, D92), the fuel card, the template that comes next (D77: learned from the order trained, or the user's My split; "Not today" skips), the day's log, and Log food with the scan camera.
- **Train** — Templates | Gyms | Exercises, the gym picker (Add Gym… in it, D89), Start Lifting / Start Cardio, My split, Ask AI for Templates.
- **History** — a journal by day with the day's food line, the month summary and the calendar.
- **Progress** — the pinned charts.
- **Profile** — the account card; Goals & tracking (Nutrition goals, Body weight, Heart rate zones, Apple Health); Settings (Personal details, Preferences, Export & backup with the Safety copy); Help (Show Tour, What's New, Send Feedback).

A running workout opens over the tabs and can be minimised to a Resume bar.

## Taxonomy

Four levels:

| Level | Example | Created by |
|---|---|---|
| Exercise | Seated Chest Press | Seeded list + user additions |
| Preset | Wide grip / Single leg | User, per exercise (D36–D38) |
| Equipment model | Life Fitness Insignia Chest Press | Seeded catalog + user additions |
| Machine instance | "Chest Press #2" | User, per gym |
| Gym | Gold's Gym Gangnam | User |

- Seeded equipment catalog ships in-app: **1877 models across 23 manufacturers** (ticket 20; 1887 minus the ten duplicate identities merged by codex-review-4), every name verified against a manufacturer or authorised-dealer listing, save six version-1 fixture names disclosed row by row — sources in `docs/catalog-sources/`. One real machine has exactly one catalog UUID; the generator fails on near-duplicate identities. Catalog updates ride app releases as a version bump through the D24 reconciler. Seeded entries have stable catalog IDs that survive updates; user-created entries live in a separate ID space (dedup deferred).
- Gyms and machine instances are **always user-created**. No gym seeding.
- **Add Exercise (D65, D66, D99)** has two tabs, Machines | Exercises, in a workout and in a template. It opens on Machines, or on Exercises when there is no gym. Add Machine… sits above the machine list there and in the Equipment sheet.
- **A new machine (D96)** is three answers: **Exercise** (what you do on it; + Another exercise, at most six), **Model** (who makes it — the machine's name; a machine with one exercise and no catalog model reads that exercise over its Model in every machine list and on the workout card, D98; required) and **Category** (the equipment type; optional, stored on the machine). New Machine is Scan Machine, those answers and the default unit; in a workout's Add Exercise → Machines its command is **Add and Log** (one save, then the first exercise is logged on the machine). A typed exercise name that exists is that exercise (never a copy); a new name makes one in the same save. Export v17 `machines[].equipmentType`.
- **AI equipment recognition (D56, D96):** one photo of a label or whole machine goes to GPT-5.6 Terra after explicit photo consent. Every answer lands on one editable screen with the three answers filled in — Model from the maker and model it read (or the maker alone), Exercise from its proposed exercise IDs, Category from its guess — and the user edits and saves there. When the maker + model resolve to exactly one seeded catalog model, and Model and that model's exercises are left as filled in, the machine is linked to it silently; otherwise `model = nil` with instance-local exercises. No same-model history is invented. The camera fills the scan sheet and the photo is cut to exactly what it showed (D99; a library photo is sent whole). The app reencodes the photo without metadata, does not retain photos, requests `store=false`, and makes no hidden retries. OpenAI API retention policies still apply. Typing the answers on New Machine is the offline and signed-out path (D96; the scan's "Type it in instead"); a catalog model is picked later with "Correct Model…" (D88 removed the on-device label reader and the manual new-model exercise suggestions). Requests go signed in through Stacked's server, which holds the OpenAI key (D60, public-beta ticket 06); the phone holds no provider key, and a key left from the private trial is deleted at launch (`LegacyOpenAIKey.purge()`).

- Each catalog model links to one or more exercises. Picking a machine auto-fills its exercise; multi-exercise stations (cable, Smith) prompt.
- Free weights are **equipment-type tags** (barbell / dumbbell / cable / smith / bodyweight), not machine instances.
- **Presets** are named variations of a movement — grips, stances, single/double (D36–D38). They belong to the exercise, are chosen when logging (a machine preselects its usual one), and **split records**: a narrow-grip best is not a wide-grip best. The preset is part of the D23 snapshot, so switching it after a set is logged starts a new entry rather than relabelling completed work — with one exception the user confirms (D95): when the sets already logged are under **None** and a preset is chosen or added, the app asks once whether they were that preset, and **Yes** files them under it. A preset can be added mid-workout from the card's "⋯" → Add Preset…, with suggestions chosen for the exercise and the machine (D95).
- Exercises carry a **load type**: `weighted | bodyweight | bodyweightPlus | assisted`. PR/prefill/chart logic respects direction — on assisted machines, *lowest* assistance wins.
- **Cardio expansion approved 2026-09-18 (D15):** one workout may contain lifting and separate cardio segments. Direction B focuses the current activity; either kind can start the workout or be added later. Optional device tracking, manual distance fallback, indoor distance/pace from supported sources and outdoor GPS are specified in [cardio spec](../work-record/cardio/spec.md). Implementation is merged; physical acceptance and user-requested presentation refinements are tracked in the cardio tickets. Weight × reps remains the strength-set shape.

## History, PRs, integrity

- **Previous performance** uses layered fallback, each layer clearly labeled (since live-workout 03, D87, it is the "Last time" section on top of the chart the live exercise opens: the most specific layer with a session, a fallback named as such):
  1. This machine
  2. Same equipment model at another gym
  3. The exercise on any equipment
- **Prefill comes only from same-machine history.** Fallback layers are reference display, never prefilled into inputs.
- Records, previous performance and prefill are keyed by preset as well as by equipment (D36) — a machine with no preset chosen is its own group, which is what every set logged before 2026-08-12 is.
- **Progress charts are per variation** (milestone 9): the chart's unit is (snapshot load type, equipment — exact machine / free-weight tag / unrecorded — preset), resolved from HISTORY, opening on the most-trained variation with a picker for the rest; a History session's chart button opens on THAT session's variation. From a live workout the chart opens over the workout on the machine in use, "Last time" on top; machines are listed by name · gym, and "All machines" (offered when two or more machines have history, per load type and preset) pools only machine sets — chosen, never a default (D87). Pooling barbell and dumbbell into one line was a defect (D36 one axis over).
- **Progress tab** (public beta ticket 16, D63, D68): user-pinned charts, lifting (per variation or "Most used"; Best set / Volume / 1RM) and cardio (per activity; Distance / Pace or Speed / Time), one panel each in the user's order; pins are an app setting outside the store. A lifting panel opens the exercise chart above; a cardio panel opens the cardio progress sheet (bests and sessions). Add Chart also offers weekly training charts (S4) and, under Nutrition, body weight, its 7-day trend, calories, protein and macros (N10).
- **History has a calendar** (marked days = finished workouts by START day, the same day the list files them under; tap a day to open the session) and a **heart-rate section per session** (average / max / active / total calories, and the 15 s-bucket graph when a series was recorded).
- **The one rewrite of frozen snapshots the app makes by itself is D51**: dumbbell-tagged sets of a barbell/machine movement are reclassified onto that movement's dumbbell exercise, once per row, with `reclassifiedAt` / `reclassifiedFromExerciseName` on the row, exported, and shown in History. Not a user edit (`historyEditedAt` untouched); Settings shows the running count. Otherwise only the user changes a snapshot: a load-type correction in History, marked as an edit (D47), correcting a machine's model with "Apply to Past Workouts Too", which refiles that machine's past entries under the new model (D10; "future only" leaves them), and filing sets logged under None under a preset they confirm (D95). Everything else stays frozen (D19/D23).
- **A workout can be named** (D50): during the workout it is just typing; renaming a logged workout is a marked history edit. The name is intent; `sourceTemplateName` stays as provenance.
- **PRs**: best weight per rep count (capped at 12 reps) + estimated 1RM (Brzycki: `weight / (1.0278 − 0.0278 × reps)`), computed at all three layers (machine, model, exercise). Only completed sets count; warmups excluded from PRs and volume. e1RM is weighted-only; assisted = least assistance per rep count, bodyweight+added = most added weight, bodyweight = most reps (D20). Volume = Σ(normalizedKg × reps), weighted exercises only, dumbbells never auto-doubled (D21).
- **Log-time snapshots**: entries denormalize context when their first set completes — stable UUIDs (exercise, machine, model, gym), the exercise's loadType, the free-weight tag, and display strings (D23). Units live per set, not in the snapshot. Deleting a gym/machine archives it; history never orphans. Correcting a machine's model prompts: apply to past workouts or future only.

## Units

- App unit preference is **Metric** (kg/km) or **U.S. customary** (lb/mi). New cardio segments snapshot the selected distance unit, including pace/speed. Existing records retain their units; manual distance entry retains the entered pair.
- Per-set unit (kg/lb). Default precedence: **machine → gym → app preference** (most specific wins; the app preference is a persisted, editable setting).
- Original `(value, unit)` preserved verbatim; normalized kg stored alongside for analytics (exactly 1 lb = 0.45359237 kg, recomputed atomically on edit, full precision — D25).
- Workout summaries derive their unit badge from actual logged sets: kg, lb, or Mixed — never just the gym default.
- Display **as entered**; a whole-view convert toggle renders every weight in the chosen unit, plain (D52 — the toggle is the user's own act, and the stored value stays as entered). Charts plot normalized values; tooltips show as-entered.
- Never imply equal displayed weights on different equipment models represent equal resistance.
- Dumbbell rule (D21): weights logged as labeled (per hand), never auto-doubled — one consistent rule, no per-platform divergence like Strong's.

## Recording experience

- Machine/gym optional on every workout and entry; workouts can start with **no gym** (home/context-free). Once chosen, equipment is remembered **per gym per exercise** (`GymExerciseMemory`). An entry's equipment freezes once its first set completes — switching machines mid-exercise starts a new entry (D19).
- **Templates are generic** exercise lists with optional planned rest and cardio targets (D56). The optional Ask AI for Templates action below Templates drafts an editable weekly set from goals, schedule and confirmed gym equipment; it never estimates starting weights. Its equipment section lets the user select/add a gym and scan machines with the D56 AI flow, preserving preferences and refreshing eligible equipment after each confirmed save. Explicit gym/machine saves survive routine cancellation; templates remain staged until Save templates. Planned cardio is snapshotted into the workout and starts recording only on an explicit Start tap. Starting a workout at a gym resolves each exercise to the last-used machine there. A finished workout can be saved as a template from the finish sheet or, later, from its History detail (the menu's "Save as Template…", offered only when it has completed sets).
- Template drift: on finishing a modified templated workout, prompt — update template / update values only / both / keep original (suppressible).
- Set types: **warmup / working / failure / drop** (D26). Drop sets count toward records and volume like working sets; only warmups are excluded. Completing a drop set does not start the rest timer, since a drop set is performed without rest.
- Any set can be deleted from its row (swipe, plus a menu action).
- **No per-machine notes** (D97, 2026-12-04): My settings (D91) was removed with its stored notes; presets (D36–D38, D95) carry a machine's way of doing an exercise. Export v18 has no `machineSettings`; a v15–v17 backup that has it still reads (the notes ignored).
- **Exercises the user adds to a machine** (D93, tester feedback 04): in New Exercise opened from a machine (a station's "New Exercise…" in the Machines tab, or "Add Exercise…" under the machine page's Exercises), a name that already exists keeps "“Face Pull” is already an exercise." (never a second exercise with that name) and gets "Use “Face Pull” at <machine>", which offers that exact exercise there and, in a workout, adds it on that machine; a new name creates the exercise and offers it there in the same save. **Scope:** at a cable station (a cable-type model whose own list includes Cable Crossover) every cable station at any gym offers it; elsewhere only that machine. A machine with no list of its own (it shows the whole catalog) takes none and has no Add Exercise…. The machine page lists added exercises after its own as "Added by you", with "Remove from Every Cable Station" / "Remove from <machine>" (long press, or a VoiceOver action); its own (catalog) exercises cannot be removed. Stored as `MachineExerciseLink` rows, never in a catalog model's `exerciseIDs` (so a catalog update keeps them); removal marks the row. Numbers stay per machine (D1/D8). The AI routine's machine inventory still uses the machine's own list only. Export v16 `machineExerciseLinks`.
- **Rest timer**: auto-starts on set completion; per-exercise durations (separate warmup vs. working; failure sets use the working duration) with global defaults (2:00 working / 1:00 warmup); local notification on finish. Per exercise the rest may instead be **heart-rate based** (D43): it ends when the heart rate drops below a threshold the user set, or when a max-wait cap expires, and the alarm says which. With no live reading it falls back to the standard duration and says so.
- **Folding a card** (D94): during a workout a card's chevron folds it to its name, superset letter and one line ("Done · 3 sets", "1 of 3 sets", "3 sets"; a "Next" tag when the next set is in it); a tap unfolds. A finished card (every set done) folds itself when a set is completed in another exercise (the row's check or the Lock Screen's Done); the card being logged in never folds itself, and no card unfolds by itself. Folds last for that workout while the app runs (through minimise and resume) and are never stored.
- Speed bar (from Strong): set rows arrive prefilled from same-machine history; confirming an untouched row is **one tap**. Adding a set inherits the last completed row's weight, unit, reps and bar, so a repeat set is one tap once the row exists. **Rows are only ever created deliberately** — completing a set does not append the next one. That was built and tried on 2026-08-22 and rejected in use; see `work-record/next-set-autofill/`.
- **Barbell bar weight** (D39–D40): an entry doing barbell work — the barbell/Smith free-weight tags, or a machine whose catalog model is a rack or Smith — can name the bar it is loaded on — a fixed list of standard bars in kg and lb, or a custom weight. The weight field then takes the plates on **one** end and the app logs `bar + 2 × plates`; the row shows the total before it is logged and history shows the breakdown. What is stored is always the **total lifted**, so records, volume and e1RM are untouched by the choice; the bar rides along as provenance and travels with prefill and carry-forward, so it is chosen once per movement. The bar carries its own unit and picking one sets the row's unit — a 20 kg bar is not a 45 lb bar, and the kg/lb toggle is disabled while a bar is chosen. Changing bars never splits an entry the way changing equipment (D19) or variation (D36) does.
- **Finish summary** (milestone 9): a two-column tile block ordered by pairs — **workout time / total volume**, **active / total calories**, **average / max heart rate** (ticket 17, 2026-09-17). Total calories are active + system basal, shown only when both exist; missing metrics are omitted and the grid compacts. Accessibility sizes use one column in the same order. Then time in zones and a **heart-rate graph** in Apple Fitness's shape: one thin floating bar per display slot spanning that slot's low to high bpm (15 s buckets, merged to at most ~110 bars; 0 = a gap, never 0 BPM, drawn as a hole), the axis labelled only at the series' own low and high, clock times at the start and thirds, the average under the plot; older mean-only series draw from the range of their means. Shared with History detail, which also shows time in zones under the graph (the same card as the receipt) whenever the workout recorded any. The series is folded once at finish from the dominant sensor's readings bounded to the workout, the other sensor filling only genuine outages or sustained terminal handoffs; the same readings feed the aggregates, so chart and numbers never disagree.
- **Dumbbell movements are their own exercises** (catalog v5, 14 rows). Where a movement has a dumbbell counterpart, the equipment sheet offers "Log as Dumbbell X instead" rather than the bare Dumbbell tag — a draft entry is re-filed in place, a frozen one continues in a new entry (D19) — so the old shape (dumbbell sets under a barbell-named exercise) cannot re-grow.
- **Copy policy** (milestone 9, ticket 06): no explanatory paragraphs. A screen may carry one short line where an action has a non-obvious CONSEQUENCE — what a delete destroys, what a template omits, "only completed sets are kept" — and nothing that merely explains the screen.
- Active workout **auto-persists every committed change** (set completion, add/delete, equipment choice, unit toggle, field commit on end-editing) — crash/force-quit loses at most in-progress keystrokes in the currently focused field. Non-negotiable.

## Nutrition

Phase 2 of 0.2.0. Decisions D69–D75, D78–D86, D87(3–4) and D92; tickets and data rules in the [nutrition spec](../work-record/nutrition/spec.md).

- **An entry is history.** Each logged food keeps its own copy of the name, serving and numbers, so editing or deleting a saved food or meal never changes a day already logged. Entries belong to a meal (Breakfast, Lunch, Dinner, Snacks), preset by the time of day. An ordinary logged entry's meal, servings, calories, protein, carbs and fat can be changed; its serving size is shown, and the other facts it stores (fiber, sugar, saturated fat, sodium) have no field there. Nothing is marked "Estimated" (D78), and the entry keeps its source.
- **Log food** (D81): tabs All / My foods / My meals / Saved foods and a search. One tap on + logs a serving, with Undo. **My foods** are foods the user creates; **Saved foods** are bookmarked from anywhere, an entry in Today's log included (D87); **Manual Add** logs a one-off without creating a food; **My meals** group foods eaten together.
- **Scan food** (D82, D83; signed in): a meal photo is logged at once as one entry named for the meal, while a card on Today shows progress. Its photo stays on the iPhone and goes to the server only for that one estimate. A food label is read by AI and opens as a food to log (D73). A typed description is estimated and logged the same way as a photo. Both kinds of entry are edited by item: the name, the meal and each item's numbers change, and the entry's totals follow from its items.
- **Barcodes** (D72, D86): the scan camera needs sign-in. A barcode already on the phone (logged before, or one of My foods) opens its food at once, with no network. Otherwise the server answers, from its cache or from the sources: Open Food Facts is preferred, then for an 880 (Korean) code the ministry's data, then USDA. Not found offers the label scan, Manual Add, and a match by the product's name when a source knows it.
- **Online search** (signed in, through the server): the user's own foods come first. A search containing Hangul goes to 식품영양성분DB, any other to USDA FoodData Central.
- **Goals** (D70, D84, D85): sex, date of birth, height, weight, activity, lose / maintain / gain, the desired weight and the pace make daily calories, protein, carbs and fat, every one editable. Signed in, the plan comes from the server; signed out, offline or refused, it is calculated on the phone. The setup is required on a new install, and Profile → Nutrition goals → Generate Goals reruns it. A change dates a new goal, so past days keep theirs. The setup prefills, and the server receives, only a weight entered in Stacked, never one read from Apple Health; the server gets the age in years, not the date of birth. **Recalculate** runs on the phone and uses the latest weight from either source.
- **Calories burned are shown, never added to the budget** (D71).
- **Body weight**: entries keep the entered `(value, unit)` plus normalized kg, like set weights.
- **Apple Health** (D74): four separate switches — read body weight, read active energy, save logged weights, save each entry's calories, protein, carbs and fat. Edits and deletes follow the app's own samples; what was read from Health is shown read-only.

## Visual design (D67, replacing D59's look)

**Soft**, in light and dark (Profile → Preferences → Appearance: System / Light / Dark, per device). The tokens and
components live in `Features/Design/Look/` (`Look.softLight`, `Look.softDark`; the measured contrast pairs are in
`FinalLook.swift`): SF Pro with bold titles and semibold figures (Google's sign-in button keeps its own required font); a `#F5F5F7` ground with a faint warm wash and white
cards on a wide faint shadow, or black with graphite cards and a hairline; the **Mono** action — black pills in light,
white in dark — on flat buttons; segmented rings; heart rate in its own pink-red. The macro colours (protein coral, carbs
amber, fat blue) are for nutrition only. Muscle FAMILIES — chest, back, shoulders, arms, legs (`MuscleFamily`) — are
muscle maps (`Assets.xcassets/MuscleMaps/`: a neutral body with the family's muscle lit in the family colour), never a
per-exercise row icon. The live lifting workout (`Look.live(dark:)`) keeps its own structure in Soft's colours and type:
round set markers, dashed draft fields, stamp check circles, the yellow "New best" highlighter, the inverse rest slab, and
a red Cancel at the top left beside minimize (a red trash symbol at accessibility text sizes). Cardio, sheets and native
Forms stay plain Soft. Motion answers the user (a set completed, a workout started, a rest ending, a new best) and steps
down under Reduce Motion. Layouts adapt to Dynamic Type: rows stack at accessibility sizes, chips wrap, tiles scale.
Changed screens are captured in their ticket at Default and AccessibilityL, light and dark. Type names and tests that say
"Floodlight" date from the look before (D59); its rules that still stand are listed in D67.

The app icon is the dumbbell in Mono: ink plates on white, with Dark and Tinted appearances
(`scripts/render-app-icon.py`). The Live Activity follows the system appearance and carries the Soft tokens as literals
(`WorkoutTrackerWidget/Shared/WorkoutActivityViews.swift`): resting (the draining ring, the countdown, +15s / Skip, the
next set, heart and sets), ready (the current set, "Now", with Done — D90 — and how the last rest ended) and cardio (the
target ring, the segment's clock, Pause / Resume, distance and pace). The buttons are App Intents that run in the app
(`WorkoutActivityCommands`); every countdown and clock is ticked by the system (D46).

## Technical direction

- Swift + SwiftUI, **iOS 26+** (D42 — the iPhone workout-session API requires it), iPhone **plus a watchOS companion** (D41), local-first: workouts and food are stored on the phone. AI and online food lookups (a barcode not yet on the phone among them) need a connection and sign-in; the scan camera needs sign-in, then opens a barcode it already knows offline; Scan Machine and Ask AI for Templates also ask for consent at first use (D56, D83, D85).
- **SwiftData** persistence; models simple; snapshots denormalized.
- **CloudKit-compatible schema** (UUID ids, optional relationships, no unique constraints); single-device for now. Export is the backup. Before an update first opens the data in a new stored format, the app tries to make a safety copy on the phone (N1); if that fails the user can try again or continue without one. The newest two are kept; Profile offers the latest, restored at the next launch.
- **Server** (D60): a Cloudflare Worker ([server/README](../server/README.md)) holds optional accounts (Sign in with Apple, Google), the training profile, the AI proxy on the developer's key with daily limits per account (D60, D75, D85), food lookups, feedback and the privacy pages. It never receives the workout or food log. The app has no third-party runtime code and works offline and signed out, except for AI and online food lookups (both need sign-in) and sending feedback (needs a connection).
- **HealthKit** is used for heart rate and workouts (D41–D45) and for weight and food (D74). The watchOS companion is source only: never built or shipped.

## Data model sketch

- `Exercise`: id, name, loadType, equipmentTypeTags, isSeeded, muscle grouping (light)
- `EquipmentModel`: id, manufacturer, modelName, linked exercise ids, equipmentType? (selectorized / plate-loaded / cable / rack-or-Smith / bodyweight station — browsing metadata only, nil = uncategorized), isSeeded (seeded rows keyed by fixed catalog UUIDs; seeding is versioned idempotent reconciliation — D24)
- `Gym`: id, name, city?, defaultUnit?, notes, archived
- `MachineInstance`: id, gym, model?, recognizedExerciseIDs (used when model is unknown), label (the Model the user gave it, D96), equipmentType? (its category, D96; a linked model's type stands in when nil), defaultUnit?, defaultPresetID? (the preset it usually is — scalar, degrades to none), archived
- `WorkoutTemplate` / `TemplateItem`: ordered exercises (scalar `order` field), target sets/reps (per set where they differ), superset grouping, optional planned rest and equipment tag; planned cardio ([cardio spec](../work-record/cardio/spec.md))
- `Workout`: id, gym?, notes, sourceTemplateID?, restEndsAt? (persisted rest-timer end), heart-rate summary captured at finish (averageHeartRate?, maxHeartRate?, activeEnergyKilocalories?, basalEnergyKilocalories?, zoneSeconds, zonesFromEstimatedMax?, heartRateSeries + heartRateSeriesLow + heartRateSeriesHigh + heartRateSeriesIntervalSeconds? — the 15 s-bucket mean/low/high behind the graph, 0 = gap; low/high empty on workouts folded before they existed — D44/D45; all absent when no sensor ran), **lifecycle**: startedAt, finishedAt? (nil = active; cancel deletes; Finish deletes uncompleted draft rows and zero-completed-set entries). At most one active workout — on conflict the newest keeps running and older strays are auto-finished
- `ExercisePreset`: id, name, scalar `order`, exercise — user-created variations (D36–D38)
- `ExerciseEntry`: workout, exercise, machine?, preset?, freeWeightTag?, scalar `order`, per-exercise rest overrides live in preferences, **context snapshot** = stable UUIDs (exercise, machine?, model?, gym?) + loadType + freeWeightTag + display strings (D23). Equipment freezes once the first set completes; changing equipment starts a new entry (D19)
- `SetRecord`: entry, scalar `order`, type, reps?, weightValue? (optional while draft — the **total** lifted, bar included), weightUnit, normalizedKg?, completedAt? (nil = not completed; only completed sets feed records/volume/prefill), barWeightValue? + barNormalizedKg? (D39: the bar this set was loaded on, as entered in the row's own unit plus normalized; nil = entered as a total. Provenance only — never subtract it from `weightValue`)
- `GymExerciseMemory`: scalar gymID/exerciseID/machineID + updatedAt; app-level upsert, duplicates resolved by latest updatedAt then id (no unique constraints allowed)
- `MachineExerciseLink`: machine? (none when it applies to every cable station), scalar exerciseID, everyCableStation, isRemoved (the row stays, so the removal wins) — exercises the user added (D93); `CardioSegment` and `WorkoutSensorSample`: owned by a workout ([cardio spec](../work-record/cardio/spec.md))
- `FoodEntry` (its own nutrition snapshot; owns `FoodPhoto` and `FoodEntryItem`), `SavedFood`, `SavedMeal` → `SavedMealItem`, `NutritionGoal` (dated), `BodyWeightEntry` — `Domain/Nutrition.swift`
- App-level preferences: unit preference (default from locale measurement system on first launch), drift-prompt suppression, global + per-exercise rest defaults, measured maximum heart rate? and birth date? (D45/D52 — zones come from 220−age until a measured max exists, unmarked on screen since D52; hidden entirely without either), seeded-catalog version, notification-permission-requested marker, remembered catalog browsing state (grouping mode + active filters per surface — display only, D23)
- All relationships optional with explicit inverses; deliberate delete rules (no `deny` — unsupported by CloudKit); ordering always via scalar fields, never implicit to-many order
- PRs are derived (computed/cached), never source-of-truth records.

## Export (milestone 3, D28–D32)

Two files, shared from Profile → Export & backup through the system share sheet — "Save to Files → iCloud Drive" is the intended backup. **The JSON is the fuller one and the one to keep as a backup**; the CSV is only a ledger of sets and cardio, for a spreadsheet. Neither carries derived data (PRs, e1RM, volume) or the shipped catalog beyond the rows the user's data references or has corrected (D28).

- **CSV** — one row per set and, since v10, one per cardio activity (`rowKind`), 51 columns: the first 37 for sets (`supersetGroupID` was added by milestone 8; `workoutTypedName` and `reclassifiedFrom` by milestone 9 — column 4 `workoutName` still means the template it came from), fully denormalized: workout, gym, exercise, machine, model display name and manufacturer, set type, reps, `weight` + `unit` + `weightKg`, completion, the preset performed, and `barWeight` + `barWeightKg` (D39 — empty when the weight was entered as a total; `weight` is the total either way, so adding them counts the bar twice). Context columns come from the entry's D23 snapshot once it has one (a draft entry reports its live equipment), so renaming a gym never rewrites old rows. RFC 4180, CRLF, UTF-8 BOM, user text verbatim (D32). It is a ledger of *sets and cardio*: templates, food, goals and everything else are not in it.
- **JSON** — the stored data as an object graph. **Not in it:** meal photos (only that an entry has one), settings kept outside the store (My split, the Progress pins, Appearance), and a running rest. `schemaVersion` **18**; `ExportSnapshot.swift` documents every version (18 removed the My settings notes, 17 added a machine's own equipment type, 16 the exercises added to a machine, 15 those notes, 14 and 13 the goal setup's fields, 12 nutrition, body weight and personal details, 11 confirmed machine exercises and routine targets, 10 cardio, 9 added `heartRateSeriesLow`/`High`, the per-bucket range beside the mean — both or neither, each the mean's length; 8 added the per-workout heart-rate series and basal energy; 7 added the D51 reclassification provenance on entries and its record in preferences; 6 added `workouts[].name`, the user's typed title, beside `sourceTemplateName`; 5 added `supersetGroupID`; 2 added `presetID`/`presetName` per entry; 3 added `barWeight`/`barWeightKg` per set; 4 added the per-workout heart-rate summary, the measured-max/birth-date preferences, and the per-exercise rest mode), sorted keys, nil properties omitted (nil *array positions* stay `null` so set targets keep their index). Written to be re-importable; reading it back is not in v1's export milestone.
- Timestamps are ISO 8601 with the device's UTC offset and fractional seconds (D31). Draft sets and the in-progress workout export, flagged (D30). The current formats are `ExportCSV.header` and `ExportSnapshot`; `work-record/milestone-3-export/spec.md` explains the first 37 columns and the JSON up to version 8.

## Strong benchmark facts we build against

- Strong has **no gym/location/machine entity**; equipment is a name suffix ("(Barbell)"). Our thesis is an unserved need.
- Strong CSV (**import DROPPED 2026-08-29, D49** — kept only as a record of the format): one row per set; columns `Date, Workout Name, Duration, Exercise Name, Set Order, Weight, Reps, Distance, Seconds, [Notes, Workout Notes,] RPE` (10/12-column variants). Hazards: **no unit column** (ask user at import), no workout ID (group by Date+Workout Name), set tags lost, equipment in name suffix (parse to tags), localized headers/semicolon delimiters possible, Duration as "2h 38m". Imported rows populate the exercise layer only and are flagged as imported.
- Our export must include what Strong's lacks: explicit units, stable UUIDs, set types, full equipment context.

## Milestones (v1)

0. Project setup — Xcode project (buildable folders), docs, repo hygiene
1. **UI prototype on sample data** — all key screens, no persistence; ends with explicit user review before anything else is built
2. Core loop on SwiftData — schema, seeding, logging, prefill, PRs, snapshots, rest timer, continuous persistence → dogfooding starts
3. CSV/JSON export (full fidelity; backup and data ownership — the only copy of your history is on one device until sync exists)
4. Progress charts (Swift Charts; normalized axes, as-entered tooltips) — **shipped inside milestone 8** (ticket 01, 2026-08-26); the as-entered tooltip landed 2026-08-29
5. ~~Strong CSV import~~ — **DROPPED 2026-08-29** at the user's request: there is no Strong history to import. The format analysis above stays for the record
6. Plate/stack calculator — **the bar half shipped early** (D39–D40, 2026-08-22): naming the bar and entering plates per side. What remains is computing *which plates* to load for a target weight, and selectorized stack increments.

7. Heart rate (D41–D45) — live bpm from AirPods/Watch, zones, calories, HR rest timer, finish summary; **merged 2026-08-25**. The watch companion target is a sketch, never run.
8. History and charts — load-type correction (D47), history editing, progress charts, supersets (D48), lock-screen Live Activity; **merged 2026-08-29**.
9. History and summary — chart per equipment + History chart button, workout name (D50), History calendar, dumbbell exercises with the D51 reclassification, finish summary with total calories and a heart-rate graph, helper copy removed; **merged 2026-09-04** (`97b656b`), six tickets, 25 Codex rounds.

Catalog curation runs as a parallel content task, shipped with releases.
