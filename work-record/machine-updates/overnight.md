# Overnight run, 2026-12-20

The user went to sleep and asked for all six tickets, one after another, without stopping. Their words:

> keep going through the tickets, making sure each one is properly cleared by review before moving on to next. Don't stop,
> unless there's absolutely something you need my approval/decision on. For most things, you can make your own decisions, or
> consult Fable. […] ignore all the backup stuff. no need for that. […] make sure handoff is clear and docs are always updated, so
> that when we start new session we don't lose information. And if context hits around 70-80% on any session, check the handoff
> and memory is clear, then clear session and work.

They want a report in the morning: important decisions, roadblocks and how they were solved, and whether the workflow was kept.

## Rules for every session tonight

1. **The coordinator** (the session that planned these tickets) starts each session and waits for it. Never start the next
   ticket yourself. Build only your ticket.
2. **Merging is approved** for a ticket whose required tests pass and whose Codex review's last line is `Verdict: clear`:
   `--ff-only` into `main` from the home checkout, pushed, remote checked. Nothing is merged without that line.
3. **Decide yourself**, and write each choice that matters in *Decisions* below with the reason. For a hard product or design
   choice, ask Fable (a `fable` subagent, with the files to read), then decide. Stay inside what the user picked.
4. **Screens** are still captured first (default and AccessibilityL, light and dark) and compared with the drawing the user
   chose; save them under `captures/<NN>/` for the morning. Do not wait for the user to look.
5. **No Gate S and no phone backup steps** (the user). The app's own safety copy, the migration tests and the format guard stay:
   they protect testers and are part of the product.
6. **Not tonight — left ready for the user:** a server deploy, publishing the privacy page, a TestFlight build, anything in App
   Store Connect, anything on the phone, and spending on new accounts or services. Build so that `main` works with the server as
   it is deployed now. Draft the words and list the step under *For the user*.
7. **Never weaken a test, skip a review finding, or call something checked that was not.** A finding you reject goes back to
   Codex with the reason.
8. **If stuck** after real attempts: narrow the ticket and record what is left, or stop with `BLOCKED` and the reason.
   A usage limit is not a blocker: note the reset time, and wait.
9. **Heavy runs:** one at a time on this Mac, two UI workers at most, none while Codex builds or tests. Use your own derived data
   path (`/tmp/wt-dd-machine`) so builds are reused.
10. **Context:** at about 70% of your context, stop starting new work: commit, push, and write a *Handoff* section at the end of
    the ticket (branch and commit, what is done and tested, what is next, the open findings, Codex's handle, anything learned),
    then end with `HANDOFF`. The coordinator starts a fresh session from it. Checkpoint before that anyway, after every step that
    would hurt to lose.
11. **At the end:** the ticket's Status and evidence, SPEC, DECISIONS (a D-number), README if behaviour changed, STATE, this log
    and the next ticket's notes are updated, reviewed with the ticket and merged. Then write the last line of your work to
    `/tmp/machine-updates/<NN>.status`: `DONE <merge commit>`, `HANDOFF <commit>` or `BLOCKED <reason>`, and stop. That file is how
    the coordinator knows; write it only when nothing is left running.

## Progress

| Ticket | Session | Result |
|---|---|---|
| 01 | | |
| 02 | | |
| 03 | | |
| 04 | | |
| 05 | | |
| 06 | | |

## Decisions

(ticket — what was decided — why)

## Roadblocks

(ticket — what happened — how it was solved, or what is left)

## For the user

- Ticket 06's accuracy has not been measured on real machines: the gym photos (two angles of about ten machines) are still needed
  before the automatic match can be trusted.
