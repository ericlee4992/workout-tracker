#!/bin/bash
# Test for scripts/check-state-size.sh and the pre-commit hook that runs it (agent-skills 09), in a throwaway repository.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cd "$tmp" && git init -q && git config user.email t@t && git config user.name t || exit 1
mkdir -p docs scripts/git-hooks sub
cp "$here/check-state-size.sh" "$here/check-secrets.sh" scripts/ && cp "$here/git-hooks/pre-commit" scripts/git-hooks/
git add -A && git commit -qm seed || exit 1
fail=0
result() { if [ "$2" = 1 ]; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
lines() { for _ in $(seq "$1"); do echo "line"; done; }
expect() {  # name, expected exit, expected text in the output ("" = no output at all)
  local out got good=0
  out=$(scripts/check-state-size.sh 2>&1); got=$?
  if [ -z "$3" ]; then [ $got -eq "$2" ] && [ -z "$out" ] && good=1
  else [ $got -eq "$2" ] && [[ "$out" == *"$3"* ]] && good=1; fi
  result "$1 (exit $got)" $good
}

lines 500 > docs/STATE.md;                       expect "long but not staged"        0 ""
lines 120 > docs/STATE.md; git add docs;         expect "at the line limit"          0 ""
lines 121 > docs/STATE.md; git add docs;         expect "one line over"              1 "121 lines"
lines 10 > docs/STATE.md;                        expect "the staged text counts, not the file on disk" 1 "121 lines"
head -c 11999 /dev/zero | tr '\0' x > docs/STATE.md; echo >> docs/STATE.md; git add docs
                                                 expect "at the size limit"          0 ""
head -c 12000 /dev/zero | tr '\0' x > docs/STATE.md; echo >> docs/STATE.md; git add docs
                                                 expect "few lines, too many bytes"  1 "12001 bytes"
out=$(cd sub && ../scripts/check-state-size.sh 2>&1); got=$?
[ $got -eq 1 ] && [[ "$out" == *"12001 bytes"* ]] && good=1 || good=0; result "from a subfolder (exit $got)" $good

# Through the hook: the warning shows and the commit still happens.
git config core.hooksPath scripts/git-hooks
out=$(git commit -m long 2>&1); got=$?
[ $got -eq 0 ] && [[ "$out" == *"WARNING: docs/STATE.md"* ]] && [ "$(git log -1 --format=%s)" = long ] && good=1 || good=0
result "the hook warns and lets the commit through (exit $got)" $good
git rm -q docs/STATE.md;                         expect "STATE deleted"              0 ""
git reset -q --hard
# The secret scan still blocks, even when STATE is too long too.
lines 200 > docs/STATE.md; printf 'key = "%s"\n' "sk""-proj-""$(printf 'a%.0s' {1..30})" > leak.txt; git add -A
before=$(git rev-parse HEAD); out=$(git commit -m leak 2>&1); got=$?
[ $got -ne 0 ] && [ "$(git rev-parse HEAD)" = "$before" ] && good=1 || good=0
result "the hook still refuses a secret (exit $got)" $good
git reset -q --hard
out=$(cd / && "$here/check-state-size.sh" 2>&1); got=$?
[ $got -eq 2 ] && [[ "$out" == *"could not"* ]] && good=1 || good=0; result "outside a repository it says so (exit $got)" $good
[ $fail -eq 0 ] && echo "all passed"; exit $fail
