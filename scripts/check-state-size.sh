#!/bin/bash
# Warns when the staged docs/STATE.md is too long for a handoff (agent-skills 09). The pre-commit hook runs it.
#
# STATE once grew to 807 lines because each session added a note instead of replacing the old one. Both limits count:
# that file's top was a few very long lines, which a line count alone would miss. It only warns (exit 1) — the hook
# never blocks a commit over it, so a checkpoint is never lost.
#
#   exit 0  short enough, or STATE is not staged · 1  too long · 2  could not check
set -uo pipefail
max_lines=120
max_bytes=12000
file=docs/STATE.md

unread() { echo "check-state-size: could not read $1 — STATE's size was not checked" >&2; exit 2; }
# From the top folder with a plain path, so it also works under `git --literal-pathspecs`.
top=$(git rev-parse --show-toplevel) && cd "$top" || unread "the repository"
staged=$(git diff --cached --name-only --diff-filter=d -- "$file") || unread "the staged files"
[ -n "$staged" ] || exit 0
# Assignments, so pipefail reports a failed read. awk counts a last line that has no newline; wc -l does not.
lines=$(git cat-file blob ":$file" | LC_ALL=C awk 'END { print NR }') || unread "the staged $file"
bytes=$(git cat-file blob ":$file" | wc -c) || unread "the staged $file"
bytes=$((bytes))
if [ "$lines" -le $max_lines ] && [ "$bytes" -le $max_bytes ]; then exit 0; fi
cat >&2 <<MESSAGE
WARNING: $file is $lines lines, $bytes bytes (limits: $max_lines lines, $max_bytes bytes). The commit goes ahead.
  STATE is a short handoff: replace old facts instead of adding to them. Finished work belongs in its ticket,
  open items in work-record/deferred-work.md. Before a large cut, copy the file to docs/archive/ (AGENTS.md).
MESSAGE
exit 1
