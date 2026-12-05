#!/bin/bash
# Test for scripts/hooks/after-testflight-upload.sh (agent-skills 06): feeds it recorded PostToolUse /
# PostToolUseFailure payloads (fixtures/, the shape Claude Code 2.1.337 sends; paths and ids scrubbed) and checks it
# adds the checklist only after a successful upload.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
hook="$here/after-testflight-upload.sh"
fail=0

run() { "$hook" < "$here/fixtures/$1"; }

silent() {  # fixture: no output, exit 0
  local out; out=$(run "$1"); local got=$?
  if [[ $got -eq 0 && -z "$out" ]]; then echo "ok   silent: $1"; else echo "FAIL silent: $1 (exit $got, output: ${out:0:80})"; fail=1; fi
}

adds() {  # fixture, then strings the added context must contain
  local name="$1"; shift
  local out; out=$(run "$name"); local got=$?
  local ctx; ctx=$(jq -r '.hookSpecificOutput.additionalContext // empty' <<< "$out" 2> /dev/null)
  local event; event=$(jq -r '.hookSpecificOutput.hookEventName // empty' <<< "$out" 2> /dev/null)
  local ok=1
  [[ $got -eq 0 && "$event" == "PostToolUse" && -n "$ctx" ]] || ok=0
  for want in "$@"; do [[ "$ctx" == *"$want"* ]] || { ok=0; echo "     missing: $want"; }; done
  if [[ $ok -eq 1 ]]; then echo "ok   adds context: $name"; else echo "FAIL adds context: $name (exit $got)"; fail=1; fi
}

adds upload-success.json "Stacked 0.2.0 (22) succeeded" "scripts/release-sync-check.sh 0.2.0 22" \
  "docs/agents/release-cross-check.md" "step 10" "step 11" "Verdict: clear"
adds upload-background.json "in the background" "UPLOAD OK" "scripts/release-sync-check.sh 0.2.0 22"
silent upload-exit-2.json          # a failed upload fires PostToolUseFailure, never registered — and silent anyway
silent upload-failed-piped.json    # `… | tee` exits 0 on a failed upload: no UPLOAD OK line
silent unrelated.json
silent mention-in-commit.json      # names the command but did not run it
silent grep-for-the-line.json      # prints the UPLOAD OK line but is not an upload

# Bad input never blocks the session.
out=$(printf 'not json testflight.sh upload' | "$hook"); got=$?
if [[ $got -eq 0 && -z "$out" ]]; then echo "ok   silent: malformed input"; else echo "FAIL malformed input ($got)"; fail=1; fi
out=$(printf '' | "$hook"); got=$?
if [[ $got -eq 0 && -z "$out" ]]; then echo "ok   silent: empty input"; else echo "FAIL empty input ($got)"; fail=1; fi

# The settings file registers this script for PostToolUse on Bash, through $CLAUDE_PROJECT_DIR.
settings="$here/../../.claude/settings.json"
registered=$(jq -r '.hooks.PostToolUse[] | select(.matcher == "Bash") | .hooks[] | select(.type == "command") | .command' "$settings" 2> /dev/null)
if [[ "$registered" == *'"$CLAUDE_PROJECT_DIR"/scripts/hooks/after-testflight-upload.sh'* ]]; then
  echo "ok   registered in .claude/settings.json"
else
  echo "FAIL not registered in .claude/settings.json (got: $registered)"; fail=1
fi

exit $fail
