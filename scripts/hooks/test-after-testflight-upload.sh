#!/bin/bash
# Test for scripts/hooks/after-testflight-upload.sh (agent-skills 06): feeds it recorded PostToolUse /
# PostToolUseFailure payloads (fixtures/, the shape Claude Code 2.1.337 sends; paths and ids scrubbed) and checks it
# adds the checklist only after a successful upload.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
hook="$here/after-testflight-upload.sh"
fail=0

run() { local f=$1; [[ $f == /* ]] || f="$here/fixtures/$f"; "$hook" < "$f"; }

silent() {  # fixture: no output, exit 0
  local out; out=$(run "$1"); local got=$?
  if [[ $got -eq 0 && -z "$out" ]]; then echo "ok   silent: ${1##*/}"; else echo "FAIL silent: ${1##*/} (exit $got, output: ${out:0:80})"; fail=1; fi
}

adds() {  # fixture, then strings the added context must contain
  local name="$1"; shift
  local out; out=$(run "$name"); local got=$?
  local ctx; ctx=$(jq -r '.hookSpecificOutput.additionalContext // empty' <<< "$out" 2> /dev/null)
  local event; event=$(jq -r '.hookSpecificOutput.hookEventName // empty' <<< "$out" 2> /dev/null)
  local ok=1
  [[ $got -eq 0 && "$event" == "PostToolUse" && -n "$ctx" ]] || ok=0
  for want in "$@"; do [[ "$ctx" == *"$want"* ]] || { ok=0; echo "     missing: $want"; }; done
  if [[ $ok -eq 1 ]]; then echo "ok   adds context: ${name##*/}"; else echo "FAIL adds context: ${name##*/} (exit $got)"; fail=1; fi
}

adds upload-success.json "Stacked 0.2.0 (22) succeeded" "scripts/release-sync-check.sh 0.2.0 22" \
  "docs/agents/release-cross-check.md" "step 10" "step 11" "Verdict: clear"
adds upload-background.json "in the background" "UPLOAD OK" "scripts/release-sync-check.sh 0.2.0 22"
silent upload-exit-2.json          # a failed upload fires PostToolUseFailure, never registered — and silent anyway
silent upload-failed-piped.json    # `… | tee` exits 0 on a failed upload: no UPLOAD OK line
silent unrelated.json
silent mention-in-commit.json      # names the command but did not run it
silent grep-for-the-line.json      # prints the UPLOAD OK line but is not an upload

# Variants of the recorded success payload: the command and stdout replaced (codex-review-06 #1, #2).
ok_out=$'Uploading Stacked-0.2.0-22-dd385f1f.xcarchive (log: /tmp/stacked-release-0.2.0-22/upload.log)\nUPLOAD OK: Upload succeeded (2026-12-04 19:08 EST)'
A=/tmp/stacked-release-0.2.0-22/Stacked-0.2.0-22-dd385f1f.xcarchive
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
v() {  # name, command, stdout -> $tmp/<name>.json
  jq --arg c "$2" --arg o "$3" '.tool_input.command = $c | .tool_response.stdout = $o' \
    "$here/fixtures/upload-success.json" > "$tmp/$1.json"
}
v dq-bash "bash \"/tmp/Health App/release-build/scripts/testflight.sh\" upload $A" "$ok_out"
v sq-direct "'/tmp/Health App/release-build/scripts/testflight.sh' upload '$A'" "$ok_out"
v cd-first "cd \"/tmp/Health App/release-build\" && scripts/testflight.sh upload \"$A\"" "$ok_out"
v home-path "~/orca/workspaces/Health\\ App/release-build/scripts/testflight.sh upload $A" "$ok_out"
v old-log "cat /tmp/previous-upload-output.log; scripts/testflight.sh upload /tmp/x/Stacked-0.2.0-23-dd385f1f.xcarchive || true" \
  $'Uploading Stacked-0.2.0-22-dd385f1f.xcarchive\nUPLOAD OK: Upload succeeded (previous run)\nUploading Stacked-0.2.0-23-dd385f1f.xcarchive\ntestflight: upload failed'
v two-uploads "scripts/testflight.sh upload /tmp/x/Stacked-0.2.0-23-1111111.xcarchive; scripts/testflight.sh upload $A" \
  $'Uploading Stacked-0.2.0-23-1111111.xcarchive\ntestflight: upload failed\n'"$ok_out"
v other-archive-output "scripts/testflight.sh upload /tmp/x/Stacked-0.2.0-23-1111111.xcarchive" "$ok_out"
v redirected "scripts/testflight.sh upload $A > /tmp/up.txt 2>&1" ""
v echo-trick "echo scripts/testflight.sh upload $A" "scripts/testflight.sh upload $A"

adds "$tmp"/dq-bash.json "Stacked 0.2.0 (22) succeeded" "release-sync-check.sh 0.2.0 22"
adds "$tmp"/sq-direct.json "Stacked 0.2.0 (22) succeeded" "release-sync-check.sh 0.2.0 22"
adds "$tmp"/cd-first.json "Stacked 0.2.0 (22) succeeded" "release-sync-check.sh 0.2.0 22"
adds "$tmp"/home-path.json "Stacked 0.2.0 (22) succeeded" "release-sync-check.sh 0.2.0 22"
conditional() {  # fixture: a reminder that asserts no success and names no build
  local out ctx; out=$(run "$1"); ctx=$(jq -r '.hookSpecificOutput.additionalContext // empty' <<< "$out" 2> /dev/null)
  if [[ "$ctx" == *"cannot tell whether that line came from this upload"* && "$ctx" != *"upload of Stacked"* \
        && "$ctx" != *"0.2.0 2"* ]]; then echo "ok   conditional only: ${1##*/}"
  else echo "FAIL conditional only: ${1##*/} (${ctx:0:100})"; fail=1; fi
}
conditional "$tmp"/old-log.json            # an old log's UPLOAD OK beside a failed new upload
conditional "$tmp"/two-uploads.json
conditional "$tmp"/other-archive-output.json   # output names another archive than the command
# Real shell commands whose output is an old upload's log (codex-review-06b #1): the command is run, its stdout
# captured, and the hook must not call it a successful upload — the upload text is a comment or a second command.
printf '%s\n' "$ok_out" > "$tmp/previous-upload-output.log"
real() {  # name, command run by bash
  local out; out=$(bash -c "$2") || { echo "FAIL $1: the command itself failed"; fail=1; }
  v "$1" "$2" "$out"
}
real comment-trick "/bin/cat $tmp/previous-upload-output.log # scripts/testflight.sh upload $A"
real comment-bare "cat $tmp/previous-upload-output.log #scripts/testflight.sh upload $A"
real echo-then-cat "echo scripts/testflight.sh upload $A > /dev/null; cat $tmp/previous-upload-output.log"
real cat-arg "cat $tmp/previous-upload-output.log scripts/testflight.sh upload $A 2> /dev/null || true"
for f in comment-trick comment-bare echo-then-cat cat-arg; do conditional "$tmp/$f.json"; done
v quoted-hash "scripts/testflight.sh upload '/tmp/a#b/Stacked-0.2.0-22-dd385f1f.xcarchive'" \
  $'Uploading Stacked-0.2.0-22-dd385f1f.xcarchive (log: /tmp/a#b/upload.log)\nUPLOAD OK: Upload succeeded (x)'
adds "$tmp"/quoted-hash.json "Stacked 0.2.0 (22) succeeded"   # a quoted # is part of the path, not a comment
v env-prefix "FOO=1 scripts/testflight.sh upload $A" "$ok_out"
conditional "$tmp"/env-prefix.json            # an unsupported shape: conservative
silent "$tmp"/redirected.json              # output went to a file: nothing to tie it to
silent "$tmp"/echo-trick.json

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
