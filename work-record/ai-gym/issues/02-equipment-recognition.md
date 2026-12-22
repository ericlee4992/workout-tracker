# 02 — AI-first equipment recognition

Type: task
Status: resolved — implemented, verified, independently cleared; merged to main

Specification: [AI gym spec](../spec.md).

## Acceptance

Whole-frame or label capture, proposed generic/exact identity, confirmed exercise mapping, model-less instance persistence/export, manual correction and existing logging integration. No history conflation.

## Evidence

Implementation at `7dc1622`; follow-up fixes and scope/results tracked in [ticket 05](05-verification-review.md).

## Verification scope / review

See spec implementation decisions S1–S8/R1–R6/M1–M5. Domain checks: request/response failure and cancellation, generic machine resolution/export/records isolation, mixed/cardio-only create/edit/start, snapshot immutability, every drift resolution, atomic week save, input bounds and unavailable IDs. UI: key/consent reachability, scanner confirm/manual correction/error/cancel, weekly draft/edit/save, template edit/start, explicit planned-cardio start, finish/discard and active replacement. Default and AccessibilityL captures of changed screens. Independent Claude findings/fixes linked from ticket 05; author cannot self-clear.

## Closure

Product code `9b0a61a`; independent [final review](../reviews/claude-final-review.md) and [final evidence addendum](../reviews/claude-final-review-addendum.md) clear private-trial merge. Main was fast-forwarded through `5895103`; this documentation checkpoint follows on the same feature branch. Software scope is resolved; [device acceptance](06-device-acceptance.md) remains open. No phone installation or public-release/recognition-accuracy clearance is claimed.
