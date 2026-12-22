# Floodlight reference: where the pictures are

This folder held 526 screenshots of the September 2026 prototypes and screens (321 MB). They were taken out on 2026-12-21 (the user's
decision, [docs-review 02](../../docs-review/issues/02-docs-audit.md)); the written design notes and the logs stay here. File names in
the logs, tickets and reviews mean the paths as they were.

The pictures are kept in Git under the tag `design/floodlight-reference-2026-12-21`. The easy way is GitHub:
<https://github.com/ericlee4992/workout-tracker/tree/design/floodlight-reference-2026-12-21/work-record/redesign-floodlight/reference>. To have them on
the Mac, copy them into a new temporary folder, which changes nothing in the project (run at the repository root):

```bash
out=$(mktemp -d) && git archive design/floodlight-reference-2026-12-21 work-record/redesign-floodlight/reference | tar -x -C "$out" && open "$out"
```

The Floodlight look itself was replaced by Soft (D67).
