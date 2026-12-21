# 06 — Scan a machine you already have: it logs

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)
Blocked by: 05 (its photos help when two machines look alike).

## What changes

- **Scan** sits next to Add Exercise on the workout screen and at the top of the Machines tab.
- The scan sends the photo **and the gym's machine list** (a number for each, its name, model, category and exercises) and asks
  whether it is one of them. This works for machines added long ago, without a saved photo.
- **Sure** → it is logged straight away, with a message naming the machine and **Not this one**. A station with several exercises
  opens its exercise list, as a tap does today.
- **Not sure** → the closest two or three, with photos where there are any, and **It's new**.
- **New** → ticket 03's page, as today.
- Outside a workout (a gym's page), a match opens the machine's page instead of adding it twice.

## Why not compare saved photos

Two machines of one brand look nearly alike, and one machine looks different from another angle. The list also covers every
machine the user has now. Saved photos are the tie-breaker, shown to the user.

## Care — a wrong match puts sets in another machine's history (D1, D23)

- "Sure" needs the AI's answer **and** the app's own check: the machine is at this gym, not deleted, and its exercises fit what
  was seen. Two machines that fit equally are never "sure".
- **Not this one** takes the exercise back out, and offers the other choices. Once a set is logged on it, D19 applies.
- The gym list is new data leaving the phone: privacy page and consent wording, approved by the user, before the deploy. Older
  app versions keep working (an extra, optional field). No photo but the one just taken is sent.
- The answer is tied to the workout and gym it was asked in: finished, changed or cancelled meanwhile → nothing is logged.
- Signed out or offline: the Machines list and its search, with a line saying why.

## Measure first

The user was asked for two photos from different angles of about ten machines they already have. Run them against their real
list before choosing what counts as sure: how often right, wrong, and unsure. **Zero wrong automatic matches** in that set is the
bar; more "not sure" is the acceptable cost. Photos stay out of the repository.

## Done when

Server tests; unit tests for every outcome; UI tests with fixtures; the measured results in this ticket; the user has tried it on
the phone; Codex clear.

**Tonight's end state** (the user is asleep, and the gym photos do not exist yet): Status **"built — measure before deploy"**, not done.
- Everything is built and tested with fixtures, and merged once Codex is clear. The server is **not deployed**, so on a phone every scan
  behaves as before: the app must handle the current server, which knows nothing of the machine list, without an error.
- "Sure" is strict: the AI names exactly one machine and says it is certain, **and** the app agrees on its own evidence (a readable brand or
  model that fits that machine and no other at the gym, and an exercise it has). Anything less goes to the choice list.
- A small measuring tool and its instructions are ready, so the user's photos can be run as soon as they exist. No made-up accuracy.
- For the user: the photos, the privacy and consent words, then the deploy.

## Notes from ticket 01

- "The top of the Machines tab": the order there is the Machines | Exercises switch, Add Machine…, then the list.
- The photo sent is the cut one (D99): measure with photos taken in the app, or cut the same way.

## Notes from ticket 05

- **A machine's photo** (D103): `machine.photo` (`MachinePhoto`, its JPEG in `data`, at most 600 px). Draw it with
  `MachineThumbnail(machine:size:)` (`Features/Gyms/MachinePhotoViews.swift`) — the photo or the category tile, decoded
  small and cached by photo id; the choice list can use it as it is. Only machines added from a scan since 05 have one.
- The scan's photo is kept only when the scan **adds** a machine (`MachineCreation.create(…, photo:)` from
  `IdentifyEquipmentSheet.commit`). Whether a scan that matches an existing machine without a photo gives it that photo is
  open: the user was asked whether a machine without a photo may add one (overnight log, *For the user*); until they say
  so, don't.
- Replace and remove go through `MachinePhotos(context:)` in the screen's own context (a change saved in another context
  was not seen by the page's machine).
- UI-test stand-ins: `-uiTestDesignMachinePhotos` (drawn photos on Iron Temple's Chest Press 2 and Lat Pulldown) and
  `-uiTestMachinePhotoPick`; both need `-uiTestReset`.
- **Codex reviewer:** `term_d43be881-4545-4046-95f2-3b641f26c6ab` (still under 20% of its context after 05's round 1 brief was
  sent — check before use).
