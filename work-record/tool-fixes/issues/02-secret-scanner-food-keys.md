# 02 — The secret scanner: know the food keys

Status: ready-for-agent
Type: improvement (script)
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Source: [documentation audit](../../docs-review/audit-2026-12-21.md) F3.

`scripts/check-secrets.sh` looks for five of the project's secret names with a value. It does not know `USDA_API_KEY`, `MFDS_API_KEY` and
`FOODSAFETY_API_KEY` (`server/src/env.ts`).

## Acceptance

- The three names are detected; tests in `scripts/test-check-secrets.sh` with values made up at run time.
- `--all` stays clean on the tree, and a mention without a value is not reported.
- server/README's sentence about what the scanner does not know is updated.

## Progress
