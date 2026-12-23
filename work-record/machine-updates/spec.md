# Machine updates (after build 23)

Status: **done 2026-12-21** — 01–05 merged and on, 06 merged and off, then turned on by [gym logging 01](../gym-logging/issues/01-turn-on-recognition.md) (D106) ([report](report-2026-12-20.md), [log](overnight.md)).
Branch with these tickets: `ericlee4992/machine-updates` (worktree `~/orca/workspaces/Health App/machine-updates`).

## What the user asked for (2026-12-20)

> - group by body part or something? in add machine. because as the list grows, there's a lot of machines and it's hard to scroll and find.
> - default to card folded when there are already multiple exercises (i.e. when u start a template).
> - After you scan machine, the scanned picture looks like it got zoomed out. just have the whole camera be the scan and the scanned picture shows what you exactly captiured.
> - when you do add exercise during workout, right now it has Exercises tab first then Machines tab. switch the order. Also In the machines tab, Add machine button is at the bottom. Let's keep that at top.
> - easier to view. ex. when u scan cable station, it shows bunch of exercises but it’s kinda hard to tell what they are. […] make some pages cleaner (like the add machine page with scan, exercise, model, etc).
> - The one im most anticipating: u scan something, and it already exists in the gym, it just logs it straight away (so u dont have to search for machine when the list grows), or if its new, just do what it does rn.

## Their answers

- A scan button on the workout screen next to Add Exercise, and at the top of the Machines tab: **yes**.
- A cable station keeps doing "just what it does right now" (its exercise list opens, the user picks).
- A small photo of each scanned machine, kept on the phone: **yes** (told that it changes the stored format).
- Groups: Chest, Back, Shoulders, Arms, Legs, Core, then cable and multi-use stations. **No recently used section** ("if you did chest yestreday and doing back today, it would show chets machiens").
- Search without the exact name: "if you just type chest, back, nautilus, hammer strength ,etc, it shows relevant machines".
- Folding: the first exercise open, the rest folded; finishing one opens the next: **yes**.
- Fonts on these pages are too big, and the layout must make sense "within 2-3 second".
- Design: scan page **A** (short list); Add Machine **A** (simple form) with **C's** category buttons, pressed in place instead of on another page. Applied to both pages: [the combined design](captures/00-options/machine-pages-final-e57.png); options shown: [scan](captures/00-options/scan-result-options-9c2.png), [Add Machine](captures/00-options/add-machine-options-9c2.png).

## Tickets, in order

| # | Ticket | Stored format | Server |
|---|---|---|---|
| [01](issues/01-quick-fixes.md) ✓ merged | Machines tab first, Add Machine on top, the photo is what you saw | — | — |
| [02](issues/02-fold-at-start.md) ✓ merged | Start folded; finishing one opens the next | — | — |
| [03](issues/03-cleaner-pages.md) ✓ merged | The scan result and Add Machine pages redrawn | — | — |
| [04](issues/04-machine-list.md) ✓ merged | Machine lists by body part, with search | — | — |
| [05](issues/05-machine-photos.md) ✓ merged | Keep a small photo of each scanned machine | **changes** (backup waived) | privacy text (deployed 2026-12-21) |
| [06](issues/06-recognise-machine.md) ✓ merged, OFF in build 24 | Scan a machine you already have: it logs — turned on by [gym logging 01](../gym-logging/issues/01-turn-on-recognition.md) (D106) | — | input deployed 2026-12-21; the privacy words with gym logging 01 |

Each: screens shown to the user before the logic, built by Claude, reviewed by Codex to clear, merged before the next
(T6). Decisions get their D-number when the ticket is built. Releases are the user's call; 01–04 could ship before 05–06.

## How it runs

- **One Claude session per ticket** (the user, 2026-12-20), all in this worktree, one at a time, in order. One Codex session
  reviews all six (AGENTS.md); its ID goes in each ticket.
- **Branches:** `ericlee4992/machine-<NN>-<slug>`. Ticket 01 branches from `ericlee4992/machine-updates`, so these tickets reach
  `main` with it; each later one branches from `origin/main` after the one before is merged.
- **A session ends** when its ticket is merged (or blocked): ticket, STATE and spec up to date and pushed, what the next ticket
  should know written in the next ticket, and the user told in plain words what changed and what to look at.
- **The next session** is started after that, with `orca agent launch --agent claude --worktree
  "path:/Users/ericlee06/orca/workspaces/Health App/machine-updates" --prompt "<prompt>"`:

```text
Build machine updates ticket <NN> (work-record/machine-updates/issues/<file>). You are in its worktree. Read AGENTS.md,
docs/STATE.md, work-record/machine-updates/spec.md ("How it runs") and the ticket, then check Git. Create the ticket's branch as
the spec says. Show the user the real screens before finishing the logic, and follow the ticket's "Care" and "Done when". Build
only this ticket; when it is merged and recorded, stop.
```
