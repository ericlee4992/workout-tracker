# 01 — The backup comparison: compare every date as a moment

Status: ready-for-agent
Type: bug (script)
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Source: [documentation audit](../../docs-review/audit-2026-12-21.md) F1.

`scripts/container-tools/compare_exports.py` compares the timestamps in `TIMESTAMP_PATHS` as moments, but that list stops at export version 11.
Newer dates (nutrition goals, body weights, machine links, food) are compared as text, so the same moment written in another time zone fails a
backup check with nothing wrong. It never hides a real difference.

## Acceptance

- Every date `ExportCollector.swift` writes in version 19 is covered, except `exportedAt`, which is left out on purpose
  (`IGNORED_TOP_LEVEL`); a check fails when a new one is in neither list.
- Tests: the same moment with another offset passes; a changed moment fails; two exports that differ only in `exportedAt` pass; a note that looks like a date is still compared as text.
- DEVELOPMENT's description of the script is brought back in line.

## Progress
