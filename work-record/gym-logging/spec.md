# Faster logging at the gym (after build 24)

Status: **01–03 done** (01 2026-12-23, 02 and 03 2026-12-24), merged and in TestFlight 0.2.0 (25), uploaded 2026-12-25, Developer group only; **04 open**, not started (tickets written 2026-12-23). Worktree `~/orca/workspaces/Health App/gym-logging`.

## What the user asked for (2026-12-23)

> 1. For the prefill weight and reps for exercise during workout, we should grey it in background so that users dont have to delete and reenter if they wanna choose different weight/reps. If the greyed prefill is right, user can just click the log set and it logs it right away.
>
> 2. For plate loaded category machine, it should function similarly to barbell weights. Like if you just enter plate for one side, it auto calculates for both sides. Or you can choose.
>
> 3. Also the feature we added last time isn't working. I scanned the same machine twice in a row, but for the second time it didnt log right away. It took me to the same page as the first time (where it shows the machine model, exercise name, category ,etc).
>
> 4. Also you should be able to scan just from the workout page instead of having to click add exercise, add machine, and then scan; for those who just rely on the scan feature. but for this to work, #3 should work properly.

## Their answers (2026-12-23)

- **Turning recognition on:** "On, my phone first. but why was it turned off?" — the option read: on in the next TestFlight build
  for the user only, tried at the gym; a wrong match is undone with "Not this one" until the first set is completed;
  Friends get it after the user says it works. Not chosen: measuring with photos first.
- **Privacy words for the machine list:** "Yes, publish it" — D104's draft, exactly as in the
  [overnight log](../machine-updates/overnight.md) (*Privacy page (06), drafted*), and updating the server before the build goes out.
- **What they typed on plate-loaded machines until now:** "A mix, or not sure" — old sets stay exactly as they are; told that
  records on those machines may jump at first.
- **A machine's empty weight:** "Plates only" — 45 a side logs 90 lb. No starting weight, nothing to set up.

## Tickets, in order

| # | Ticket | Request | Stored format | Server |
|---|---|---|---|---|
| [01](issues/01-turn-on-recognition.md) | Scan a machine you have, from the workout page: on | 3, 4 | — | privacy words: deploy |
| [02](issues/02-grey-prefill.md) | Last time's numbers in grey: type over them, or just log | 1 | two added fields on a set (the user, 2026-12-24) | — |
| [03](issues/03-plates-per-side.md) | Plate-loaded machines: type one side | 2 | one added field on a set (the user, 2026-12-24) | — |
| [04](issues/04-workout-open-across-the-update.md) | Found by build 25's release review: old numbers still offered in a workout left open across the update, or after a category change mid-workout; not started, before Friends get a build | — | — | — |

02 builds on [weights saved unchanged](../weight-precision/issues/01-keep-unedited-weights.md), done first in the same session.
03 comes after 02: both change `LiveSetRow`.

## How it runs

As [machine updates](../machine-updates/spec.md) ("How it runs"): one Claude session per ticket, all in this worktree, one at a time,
in order; each on its own branch `ericlee4992/gym-<NN>-<slug>` (01 from `ericlee4992/gym-logging`, so these tickets reach `main` with
it; later ones from `origin/main`); one Codex session reviews all; merged before the next starts. Decisions get their D-number when
the ticket is built. When a ticket is merged and recorded, start the next session with `orca agent launch --agent claude --worktree
"path:/Users/ericlee06/orca/workspaces/Health App/gym-logging" --prompt "<prompt>"`:

```text
Build gym-logging ticket <NN> (work-record/gym-logging/issues/<file>). You are in its worktree. Read AGENTS.md, docs/STATE.md,
work-record/gym-logging/spec.md and the ticket, then check Git. Create the ticket's branch as the spec says. Show the user the real
screens before finishing the logic. Build only this ticket; when it is merged and recorded, start the next one as the spec says, and stop.
```

After 03, stop: the release (build 25: version, What's New, the test note) is the user's to ask for, with the
`testflight-release` skill. **Build 25 goes to the Developer group only** until the user says recognition works at the gym.
