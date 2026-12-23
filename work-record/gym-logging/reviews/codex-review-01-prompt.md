# Codex review — gym logging 01, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/gym-logging`. Branch `ericlee4992/gym-01-turn-on-recognition`.
**Diff range: `342bb23e..HEAD`** (the tip named in the message that sent you here). No stored-format change. This ticket turns
on a feature built and reviewed OFF (machine updates 06, D104) and widens where it runs: **a wrong automatic log puts sets in
another machine's history (D1, D23), and a list sent that the privacy page does not mention breaks a promise. Look hardest there.**

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket `work-record/gym-logging/issues/01-turn-on-recognition.md` and `work-record/gym-logging/spec.md` (the user's words and answers).
- `docs/DECISIONS.md` **D106** (new), D104, D105, D101, D96, D19; `docs/SPEC.md`, the "Recognising a machine you already have" bullet.
- `work-record/machine-updates/reviews/codex-review-06c.md` (your last word on the rule, which this ticket must not loosen).

## Review questions

1. **On, everywhere it should be and nowhere else.** `MachineRecognition.isOn = true`; `isEnabled` and `-machineRecognition` are gone.
   Trace every `IdentifyEquipmentSheet(` and `MachineEditorSheet(` call: which send the machine list, which log, which only show?
   New Machine from a gym's page, a template (`TemplateMachinesTab`), the Equipment sheet (`MachinePickerSheet`) and Ask AI must
   stay `.off` and send no list. Is the "sure" rule in `Domain/MachineRecognition.swift` unchanged?
2. **New Machine's scan in a workout** (`NewMachineForm.swift`, `WorkoutMachineScan` in `Scan/ScanMatching.swift`,
   `AddByMachineSheet.swift`, `MachineEditorSheet.swift`). One log per scan, never two (`onAdded` and `logNew`); the right workout, gym
   and machine at each write; the sheets close in every outcome (logged, card opened, All machines, new, cancelled, a machine saved
   whose log failed, then closed) and nothing is lost or logged on Cancel. `sharedAttempt` with `.log`: a machine saved by the
   form or the scan and then retried.
3. **Kept answers.** `ScanMatchNote.seed`/`defaultUnit`: Not this one → It's new starts from what New Machine had, including its unit,
   and never from another scan's. `picksFromList` in `IdentifyEquipmentSheet.swift`: with `onManual` and `onPickFromList` both given,
   does every failure go back to typing, and the workout's own Scan Machine still to the list?
4. **Privacy page** (`server/src/pages.ts`, `server/test/auth.test.ts`). The first change must be D104's approved draft word for word
   (`work-record/machine-updates/overnight.md`, *Privacy page (06), drafted*; line wrapping aside). The second was approved by the
   user on 2026-12-23: "There are two exceptions. The first is …" and "The second is Scan Machine: when a scan looks for a machine
   you already have, the list of machines at that gym is sent with the photo, also described there." Does the whole page, `/support`
   included, now match what `Request.make`/`Request.json` really send and when? **Wording beyond these needs the user:** report it,
   with a proposed sentence. The date is the planned deploy day and moves if the deploy does.
5. **The deploy.** Deployed today is `8889ed13` (`debd2262`). `git diff 8889ed13..HEAD -- server`: anything besides the page, its test,
   README and a comment in `env.ts`?
6. **Screens.** `LiveAddBlock` in `LiveWorkoutPieces.swift`: the round camera button (label "Scan Machine", 44 pt, heights beside the
   filled and outlined Add Exercise, AccessibilityL beside Add Cardio), and the no-gym line (when it shows and goes). The user chose
   both. Captures: `work-record/gym-logging/captures/01/`.
7. **Tests.** Would each new test in `MachineRecognitionUITests` fail without its change? Any test elsewhere passing only because
   recognition used to be off?
8. **Claims.** D106, the "amended" notes on D104/D105, SPEC, README, `deferred-work.md`, `measure-06.md`, `machine-updates/spec.md` and STATE
   against the code. README must not say build 24 has it. Nothing may claim a measured accuracy.

## What to run

Per AGENTS.md: build; the affected unit tests (`MachineRecognitionTests`, `MachineRecognitionStoreTests`, `AIServerClientTests`, and any you
judge affected); `cd server && npm test`; the UI class `MachineRecognitionUITests`. Use **WT-Redesign-2**
(`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-gym01-codex`; at most two UI workers. The author runs nothing
heavy meanwhile. Then inspect the author's results (paths in the ticket's *Evidence*).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, OpenAI calls or desktop control.

## Report

Write `work-record/gym-logging/reviews/codex-review-01.md`: numbered findings with severity P0–P3, file:line, the failure scenario and a
suggested fix; what you ran, with counts and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
