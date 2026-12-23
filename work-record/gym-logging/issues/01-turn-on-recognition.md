# 01 — Scan a machine you already have, from the workout page: turn it on

Status: ready-for-agent
Type: feature (turn-on)
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [gym logging](../spec.md) (requests 3 and 4). Built in [machine-updates 06](../../machine-updates/issues/06-recognise-machine.md). Decisions: D101, D104, D105.

## The problem

The user scanned the same machine twice and got the new-machine page both times. Nothing is broken: `MachineRecognition.isOn = false`
(`Domain/MachineRecognition.swift`) in every build so far, so no machine list is sent, nothing is matched and the workout page's
Scan Machine button is hidden. Turning it on alone does **not** fix the way they scanned:

- **Add Exercise → Add Machine… → Scan Machine never matches**, on or off: `NewMachineForm.swift:97` opens the scan with the default
  `matching: .off` (D104: "New Machine's own scan still adds").

## What changes

1. Recognition on, for everyone who has the build.
2. **New Machine's scan, opened from a running workout, recognises too**, with the outcomes Scan Machine has: sure → logged, and the
   sheets close; not sure → the choices; new → the page as today, with what was typed kept. This reopens D104's "New Machine's own
   scan still adds" for the workout. From a template, a gym's page or the Equipment sheet it stays as it is, unless it is as simple
   there to show "Already at <gym>"; say which in the decision.
3. The workout page's **Scan Machine** beside Add Exercise appears (request 4). A workout with no gym has no machine list and shows
   no button today: check what a user who only scans sees then, and propose the smallest honest answer.

## Decision to record

A new D-number that reopens D104's "OFF until measured" and ticket 06's bar (zero wrong matches on the user's photos): the user chose
"On, my phone first" on 2026-12-23, with the gym visit in place of the photo test. Do not loosen the "sure" rule in this ticket.

## Order (the app must never send the list before the privacy page says so)

1. Build and test on the branch; Codex clear.
2. D104's approved words in `server/src/pages.ts`, exactly; `POLICY_EFFECTIVE_DATE` = the deploy day; server tests; deploy; check the
   live page. The user approved the words and the deploy on 2026-12-23. If a word must differ, ask again.
3. Only then merge the turned-on app to `main`.

STATE and the next release record say: build 25 is for the Developer group only until the user says it works at the gym.

## Tell the user (do not promise "always logs")

By the rule as built, a machine is logged by itself only when the phone can read its identifying words in the photo. It asks instead
(one tap on a short list) when the machine is named only by its exercise or category ("Leg Press"), when its name is only a maker
that another machine there also has, when the photo came from the library, or when the machine has no exercises of its own. Say
this in plain words, with an example.

For the gym check, ask the user to note which machines logged, which asked and which were wrong. If too many ask, that is a follow-up
ticket with those cases as its evidence.

## Done when

- The user's own path has a UI test: in a workout, add a machine by scanning it, scan it again from **both** Scan Machine and Add
  Exercise → Add Machine… → Scan Machine; it is logged, not offered as new. A station and a "not sure" from the second path too.
- Tests that relied on "off" by default are found and fixed for the right reason; `-machineRecognition` is removed or, if kept, sits
  behind `WorkoutTrackerStore.fixtureIsEnabled` ([deferred work](../../deferred-work.md)).
- The server is deployed and the live page checked; README has its line; deferred work's turn-on item is updated and its phone check open.
- Codex clear; merged; STATE current.

## Progress
