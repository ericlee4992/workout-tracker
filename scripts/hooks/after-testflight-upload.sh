#!/bin/bash
# Claude Code PostToolUse hook (Bash), registered in .claude/settings.json — agent-skills 06.
#
# After a successful `scripts/testflight.sh upload`, it adds the after-upload checklist (testflight-release steps 10
# and 11: the records, the sync check, the Fable cross-check) to the session's context. It runs nothing itself: at
# that moment the release record and STATE do not yet say the build was uploaded.
#
# What Claude Code sends (checked 2026-12-04, Claude Code 2.1.337): a Bash command that exits non-zero fires
# PostToolUseFailure, not PostToolUse, and the PostToolUse payload carries `tool_response.stdout` but no exit code.
# So "succeeded" here means: this is a PostToolUse event, the command invokes `testflight.sh upload`, AND its stdout
# has the script's `UPLOAD OK:` line. The stdout check matters: `testflight.sh upload … | tee log` exits 0 even when
# the upload failed. A command run with run_in_background fires at once with empty stdout, so it gets a reminder
# instead (the result is not visible to the hook).
#
# Silent (no output, exit 0) for every other command, and on any parse problem: a hook must never block the session.
set -u

input=$(cat) || exit 0
# Cheap filter first: almost every Bash call ends here without starting jq.
case "$input" in *testflight.sh*upload*) ;; *) exit 0 ;; esac
command -v jq > /dev/null 2>&1 || exit 0

field() { jq -r "$1 // empty" <<< "$input" 2> /dev/null; }
[ "$(field .hook_event_name)" = "PostToolUse" ] || exit 0
[ "$(field .tool_name)" = "Bash" ] || exit 0
cmd=$(field .tool_input.command)
# An invocation of the script, not a mention inside a word: `scripts/testflight.sh upload`, `./testflight.sh upload`,
# `bash scripts/testflight.sh upload`. A commit message that quotes it still matches here; the stdout check below
# keeps that silent.
grep -Eq '(^|[^[:alnum:]_.-])testflight\.sh[[:space:]]+upload([[:space:]]|$)' <<< "$cmd" || exit 0

stdout=$(field .tool_response.stdout)
background=$(field .tool_response.backgroundTaskId)

# Version and build from the archive name (`Stacked-<version>-<build>-<commit>.xcarchive`), printed by the script
# ("Uploading …") and passed on its command line.
archive_name=$(grep -Eo 'Stacked-[0-9][0-9.]*-[0-9]+-[0-9a-f]+\.xcarchive' <<< "$stdout"$'\n'"$cmd" | head -1)
version="<version>"; build="<build>"
if [ -n "$archive_name" ]; then
  version=$(sed -E 's/^Stacked-([0-9.]+)-([0-9]+)-.*/\1/' <<< "$archive_name")
  build=$(sed -E 's/^Stacked-([0-9.]+)-([0-9]+)-.*/\2/' <<< "$archive_name")
fi

emit() {  # context for the model, one line for the user
  jq -n --arg ctx "$1" --arg msg "$2" \
    '{systemMessage: $msg, hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
}

if [ -n "$background" ]; then
  emit "after-testflight-upload hook: \`testflight.sh upload\` was started in the background, so this hook cannot see \
whether it succeeded. When the background task ends, read its output: only if it prints \"UPLOAD OK\" do \
testflight-release step 10 (Record and hand over) and then step 11 (After-upload check: \
\`scripts/release-sync-check.sh $version $build\`, then the Fable cross-check per docs/agents/release-cross-check.md). \
Next time run the upload in the foreground so the hook sees the result." \
    "TestFlight upload started in the background: step 11 (after-upload check) waits for UPLOAD OK"
  exit 0
fi

grep -q '^UPLOAD OK:' <<< "$stdout" || exit 0

emit "after-testflight-upload hook: the TestFlight upload of Stacked $version ($build) succeeded${archive_name:+ ($archive_name)}. \
The release is not done yet. Follow the testflight-release skill: \
(1) step 10, Record and hand over — the record's upload line and the user's next steps, STATE's Updated line and first \
RESUME HERE bullet, commit and push the release branch, fast-forward main from the home checkout, watch GitHub Tests; \
(2) step 11, After-upload check — from the release worktree run \`scripts/release-sync-check.sh $version $build\` and fix \
every FAIL until it prints \"SYNC CHECK: clean\"; then start (or reuse) the Fable cross-check agent with the brief in \
docs/agents/release-cross-check.md, fix what its report finds, send it back until its report ends \
\"Verdict: clear\", and write that verdict into the release record. Tell the user when step 11 is clear." \
  "TestFlight upload OK: after-upload checklist added (testflight-release steps 10–11)"
exit 0
