#!/bin/bash
# Claude Code PostToolUse hook (Bash), registered in .claude/settings.json — agent-skills 06.
#
# After a successful `scripts/testflight.sh upload`, it adds the after-upload checklist (testflight-release steps 10
# and 11: the records, the sync check, the Fable cross-check) to the session's context. It runs nothing itself: at
# that moment the release record and STATE do not yet say the build was uploaded.
#
# What Claude Code sends (checked 2026-12-04, Claude Code 2.1.337): a Bash command that exits non-zero fires
# PostToolUseFailure, not PostToolUse, and the PostToolUse payload carries `tool_response.stdout` but no exit code.
# So "succeeded" here means: a PostToolUse event; the command is a single `testflight.sh upload <archive>` (optionally
# after `cd <dir> &&`, quoted paths allowed); its stdout is that upload's own — one "Uploading <that archive>" line, the
# last line "UPLOAD OK:". Then the checklist names the build from the archive. Two weaker cases get a conditional
# reminder that asserts no success: an UPLOAD OK line from a compound command (`upload … | tee log` exits 0 even when
# the upload failed; an old log can sit beside a new upload), and a single upload run in the background (it fires at
# once with empty stdout).
#
# Silent (no output, exit 0) for everything else — including any upload whose output has no UPLOAD OK line — and on any
# parse problem: a hook must never block the session.
set -u

input=$(cat) || exit 0
# Cheap filter first: almost every Bash call ends here without starting jq.
case "$input" in *testflight.sh*upload*) ;; *) exit 0 ;; esac
command -v jq > /dev/null 2>&1 || exit 0

field() { jq -r "$1 // empty" <<< "$input" 2> /dev/null; }
[ "$(field .hook_event_name)" = "PostToolUse" ] || exit 0
[ "$(field .tool_name)" = "Bash" ] || exit 0
cmd=$(field .tool_input.command)
stdout=$(field .tool_response.stdout)
background=$(field .tool_response.backgroundTaskId)

# Some mention of an upload in the command, quotes removed (not inside a longer name like `xtestflight.sh`); the exact
# shape is checked below.
plain=$(tr -d "\"'" <<< "$cmd")
grep -Eq '(^|[[:space:]/;&|(])testflight\.sh[[:space:]]+upload([[:space:]]|$)' <<< "$plain" || exit 0

# A *single* upload, read with a shell tokenizer (Python's shlex; nothing is evaluated), so quoted paths keep their
# spaces and a comment or a second command is never part of the script's path. The accepted shapes, and nothing else:
#   [cd <dir> &&] [bash|sh] <path>/testflight.sh upload <archive>
# Any operator (; | & < > ( )), comment, `$` or backquote, or a token that does not fit makes it "not single" — then
# the output cannot be tied to the upload (below). Prints the archive argument, or nothing.
single=$(python3 -I -c '
import os, shlex, sys
cmd = sys.argv[1]
if "$" in cmd or "`" in cmd:
    sys.exit(0)
def tokens(commenters):
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=";&|<>()")
    lex.whitespace_split = True
    lex.commenters = commenters
    return list(lex)
try:
    t = tokens("")
    if tokens("#") != t:          # an unquoted # starts a comment: not a plain upload
        sys.exit(0)
except ValueError:                 # unbalanced quotes
    sys.exit(0)
if len(t) >= 3 and t[0] == "cd" and t[2] == "&&":
    t = t[3:]
if t[:1] in (["bash"], ["sh"]):
    t = t[1:]
if len(t) == 3 and os.path.basename(t[0]) == "testflight.sh" and t[1] == "upload" \
        and not any(c in t[2] for c in ";&|<>()"):
    print(t[2])
' "$cmd" 2> /dev/null)

# Version and build from the archive this command uploads (`Stacked-<version>-<build>-<commit>.xcarchive`).
archive_name=""; version="<version>"; build="<build>"
if [ -n "$single" ]; then
  archive_name=$(basename "$single")
  if [[ "$archive_name" =~ ^Stacked-([0-9][0-9.]*)-([0-9]+)-[0-9a-f]+\.xcarchive$ ]]; then
    version=${BASH_REMATCH[1]}; build=${BASH_REMATCH[2]}
  fi
fi

emit() {  # context for the model, one line for the user
  jq -n --arg ctx "$1" --arg msg "$2" \
    '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
}
steps="testflight-release step 10 (Record and hand over) and then step 11 (After-upload check: \
\`scripts/release-sync-check.sh <version> <build>\`, then the Fable cross-check per docs/agents/release-cross-check.md)"

if [ -n "$background" ]; then
  [ -n "$single" ] || exit 0
  emit "after-testflight-upload hook: \`testflight.sh upload\` ($archive_name) was started in the background, so this \
hook cannot see whether it succeeded. When the background task ends, read its output: only if its last line is \
\"UPLOAD OK: …\" do ${steps/<version> <build>/$version $build}. Next time run the upload in the foreground as its own \
command so the hook sees the result." \
    "TestFlight upload started in the background: step 11 (after-upload check) waits for UPLOAD OK"
  exit 0
fi

grep -q '^UPLOAD OK:' <<< "$stdout" || exit 0

# Definite success only when the output is this upload's own: one "Uploading <this archive>" line and the last
# non-empty line "UPLOAD OK:". Anything else that printed UPLOAD OK (a compound command, an old log shown beside a new
# upload) gets a conditional reminder that asserts nothing and names no build.
uploading=$(grep -c '^Uploading ' <<< "$stdout")
last=$(grep -v '^[[:space:]]*$' <<< "$stdout" | tail -1)
if [ -z "$single" ] || [ "$uploading" -ne 1 ] || ! grep -q "^Uploading $archive_name " <<< "$stdout" \
   || [[ "$last" != "UPLOAD OK:"* ]]; then
  emit "after-testflight-upload hook: a command that included \`testflight.sh upload\` printed an \"UPLOAD OK\" line, \
but the hook cannot tell whether that line came from this upload (a compound command, or more than one upload or \
log in the output). Read the output: only if this command's upload succeeded do ${steps}. Run the upload as its own \
command next time." \
    "TestFlight upload output is ambiguous: check it before step 11"
  exit 0
fi

emit "after-testflight-upload hook: the TestFlight upload of Stacked $version ($build) succeeded ($archive_name). \
The release is not done yet. Follow the testflight-release skill: \
(1) step 10, Record and hand over — the record's upload line and the user's next steps, STATE's Updated line and first \
RESUME HERE bullet, commit and push the release branch, fast-forward main from the home checkout, watch GitHub Tests; \
(2) step 11, After-upload check — from the release worktree run \`scripts/release-sync-check.sh $version $build\` and fix \
every FAIL until it prints \"SYNC CHECK: clean\"; then start (or reuse) the Fable cross-check agent with the brief in \
docs/agents/release-cross-check.md, fix what its report finds, send it back until its report ends \
\"Verdict: clear\", and write that verdict into the release record. Tell the user when step 11 is clear." \
  "TestFlight upload OK: after-upload checklist added (testflight-release steps 10–11)"
exit 0
