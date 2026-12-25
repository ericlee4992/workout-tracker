# Historical handoffs

These snapshots preserve prior progress, decisions as understood at the time, and incident
details. They contain superseded instructions and conflicting historical states. Start with
[current STATE](../STATE.md); consult a snapshot when investigating a past change or incident.
Stable decisions remain in [DECISIONS](../DECISIONS.md), detailed ticket records in
[`work-record/`](../../work-record/), and reusable procedures in [DEVELOPMENT](../DEVELOPMENT.md).

| Snapshot | Provenance |
|---|---|
| [STATE before release 0.2.0 (25)](STATE-2026-12-24-before-release-25.md) | Byte-for-byte copy at `b6a2d6f3`; builds 23 and 24, machine updates, gym logging 01–03 just merged |
| [STATE before the docs consistency pass](STATE-2026-12-20-before-docs-consistency.md) | Byte-for-byte copy at `673abc6d`; TestFlight builds 5–23, the Soft redesign, nutrition, tester feedback, the Orca → Paseo move, and every dated note up to 2026-12-05 |
| [STATE before TestFlight](STATE-2026-10-13-before-testflight.md) | Byte-for-byte copy at `936b18f`; Floodlight delivery, the Oct 10–11 free re-sign with live-workout fixes 01/02, the Oct 3 public-beta handoff |
| [STATE before Floodlight merge](STATE-2026-09-29-before-floodlight-merge.md) | Byte-for-byte copy at `957189c`; the per-ticket Floodlight redesign handoff (tickets 02–13, branch map, user decisions), the September 22 installation and the AI/cardio open items |
| [STATE before September 24 handoff](STATE-2026-09-24-before-session-handoff.md) | Byte-for-byte copy at `40f3f65`; September 22 installation and full prior verification/context |
| [STATE before AI follow-up installation](STATE-2026-09-22-before-followup-install.md) | Byte-for-byte copy at `7e96a82`; verified/merged follow-up awaiting installation |
| [STATE before template visibility/scanning follow-up](STATE-2026-09-22-before-template-followup.md) | Byte-for-byte copy at `5a894da`; September 20 AI installation, verification and still-open device acceptance |
| [STATE before AI gym implementation](STATE-2026-09-20-before-ai-gym.md) | Byte-for-byte copy at `17e42a0`; installed cardio/unit build, prior verification and unresolved physical acceptance |
| [STATE before September 20 session handoff](STATE-2026-09-20-before-session-handoff.md) | Byte-for-byte copy at `6102b5d`, after the installed unit-system update and targeted-verification policy |
| [STATE before app unit systems/indoor cleanup](STATE-2026-09-19-before-cardio-units.md) | Byte-for-byte copy at `e457493`, before Metric/U.S. customary defaults and removal of automatic indoor source details |
| [STATE before arrowless Start/outdoor cleanup](STATE-2026-09-19-before-compact-start-outdoor.md) | Byte-for-byte copy at `0e16a8c`, before the user reopened the stacked Start choice and requested removal of the outdoor GPS section |
| [STATE before Start capsule restoration](STATE-2026-09-19-before-start-capsules.md) | Byte-for-byte copy at `62f9469`, after UI refinements were installed and before the user rejected the text-only start buttons |
| [STATE before cardio UI refinements](STATE-2026-09-18-before-cardio-ui-refinements.md) | Byte-for-byte copy at `21ef98f`, before the user confirmed indoor distance with AirPods Pro 3 and requested presentation changes |
| [STATE before cardio handoff](STATE-2026-09-18-before-cardio-handoff.md) | Byte-for-byte copy at `b845a3a`, after successful installation and the disconnected launch attempts, before the clean-session checkpoint |
| [STATE before cardio implementation](STATE-2026-09-18-before-cardio-implementation.md) | Byte-for-byte copy at `14982e7`, after direction B was selected and before the optional-device policy and build were authorized |
| [STATE before cardio design](STATE-2026-09-17-before-cardio-design.md) | Byte-for-byte copy at `e51695b`, before the user requested gym/outdoor cardio designs and confirmed the sets ring works |
| [STATE before Graft handoff](STATE-2026-09-17-before-graft-handoff.md) | Byte-for-byte copy at `f89dcde`, after ticket 17 was installed and launched, before the Graft/new-session checkpoint |
| [STATE before Codex setup](STATE-2026-09-17-before-codex-setup.md) | Byte-for-byte copy of `docs/STATE.md` at `9b9feef`, before the 2026-09-17 documentation reorganization; includes handoffs through ticket 16 and historical environment notes |
| [DECISIONS' old lists](DECISIONS-2026-12-21-deferred-and-reviews.md) | "Deferred / open" and the August 2026 "Reviews", moved out of `docs/DECISIONS.md` word for word 2026-12-21 |
| [CLAUDE before Codex setup](CLAUDE-2026-09-17-before-codex-setup.md) | Byte-for-byte copy of `CLAUDE.md` at `9b9feef`; the shared guide has moved to root `AGENTS.md` |

Snapshots keep their original text. Backtick paths inside them are relative to the repository
root, as they were before archival. Links inside them were written for `docs/` and do not work from here; review files they name are
now in each feature's `reviews/` folder. Record new decisions and status in their current source
of truth rather than editing a snapshot to look current. Git retains the earlier revisions too.
