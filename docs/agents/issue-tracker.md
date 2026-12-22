# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `work-record/`.

## Conventions

- One feature per directory: `work-record/<feature-slug>/`
- The spec is `work-record/<feature-slug>/spec.md`
- Implementation issues are one file per ticket at `work-record/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01` — never a single combined tickets file
- Triage state is recorded as a `Status:` line near the top of each issue file (see `triage-labels.md` for the role strings)
- Review briefs and reports are in `work-record/<feature-slug>/reviews/` (names: the `review-round` skill). Releases are the exception: everything stays in `work-record/release/`
- Screenshots for a ticket go in `work-record/<feature-slug>/captures/` (older folders say `screenshots/`)
- A number may be missing where a ticket moved or was dropped; the folder's spec says so
- Comments and conversation history append to the bottom of the file under a `## Comments` heading

## Status words

A ticket nobody has started carries a [triage label](triage-labels.md). After that:

| Word | Meaning |
|---|---|
| `claimed`, `in progress` | Being worked on |
| `review clear` | The reviewer cleared it; not merged yet |
| `done`, `resolved` | Finished and merged (`resolved` in older tickets) |
| `superseded` | Replaced by another ticket or plan; do not pick it up |
| `wontfix`, `closed` | Decided against |

The status line decides, not the checkboxes: older finished tickets have unticked ones. When a ticket closes with a check still open, that check
goes in [deferred work](../../work-record/deferred-work.md). Update the line when the branch merges.

## When a skill says "publish to the issue tracker"

A spec: `work-record/<feature-slug>/spec.md`. A ticket: `work-record/<feature-slug>/issues/<NN>-<slug>.md`. Create the folders if needed.

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the issue number directly.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `work-record/<effort>/map.md` — the Notes / Decisions-so-far / Fog body.
- **Child ticket**: `work-record/<effort>/issues/NN-<slug>.md`, numbered from `01`, with the question in the body. A `Type:` line records the ticket type (`research`/`prototype`/`grilling`/`task`); a `Status:` line records `claimed`/`resolved`.
- **Blocking**: a `Blocked by: NN, NN` line near the top. A ticket is unblocked when every file it lists is `resolved`.
- **Frontier**: scan `work-record/<effort>/issues/` for files that are open, unblocked, and unclaimed; first by number wins.
- **Claim**: set `Status: claimed` and save before any work.
- **Resolve**: append the answer under an `## Answer` heading, set `Status: resolved`, then append a context pointer (gist + link) to the map's Decisions-so-far in `map.md`.
