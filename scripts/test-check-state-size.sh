#!/bin/bash
# Test for scripts/check-state-size.sh and the hooks that run it (agent-skills 09), in a throwaway repository.
set -uo pipefail
# Git sets GIT_DIR, GIT_INDEX_FILE and others inside a hook; left alone, the commands below would act on that repository.
vars=$(git rev-parse --local-env-vars) && unset $vars || { echo "could not clear git's environment"; exit 1; }
here="$(cd "$(dirname "$0")" && pwd)"
tmp=$(mktemp -d) && [ -n "$tmp" ] && tmp=$(cd "$tmp" && pwd -P) || { echo "no temporary folder"; exit 1; }
trap 'rm -rf "$tmp"' EXIT
repo="$tmp/a repo"
mkdir "$repo" && cd "$repo" && git init -q -b main || exit 1
[ "$(git rev-parse --show-toplevel)" = "$repo" ] && [ "$(git rev-parse --absolute-git-dir)" = "$repo/.git" ] \
  || { echo "the fixture is not its own repository — stopping"; exit 1; }
git config user.email t@t && git config user.name t && mkdir -p docs scripts/git-hooks sub "$tmp/bin" || exit 1
cp "$here/check-state-size.sh" "$here/check-secrets.sh" scripts/ && cp "$here"/git-hooks/* scripts/git-hooks/ || exit 1
git add -A && git commit -qm seed || exit 1

fail=0
result() { if [ "$2" = 1 ]; then echo "ok   $1"; else echo "FAIL $1"; fail=1; fi; }
lines() { for _ in $(seq "$1"); do echo "line"; done; }
stage() { cat > docs/STATE.md; git add docs; }
expect() {  # name, expected exit, expected text ("" = no output at all), command (default: the check)
  local name=$1 want=$2 text=$3 out got good=0; shift 3; [ $# -gt 0 ] || set -- scripts/check-state-size.sh
  out=$("$@" 2>&1); got=$?
  if [ $got -eq "$want" ]; then
    if [ -z "$text" ]; then [ -z "$out" ] && good=1; else [[ "$out" == *"$text"* ]] && good=1; fi
  fi
  result "$name (exit $got)" $good
}

# --- The check
lines 500 > docs/STATE.md;                       expect "long but not staged"                    0 ""
lines 120 | stage;                               expect "at the line limit"                      0 ""
lines 121 | stage;                               expect "one line over"                          1 "121 lines"
lines 10 > docs/STATE.md;                        expect "the staged text counts, not the disk's" 1 "121 lines"
{ lines 119; printf last; } | stage;             expect "120 lines, no final newline"            0 ""
{ lines 120; printf last; } | stage;             expect "121 lines, no final newline"            1 "121 lines"
{ head -c 11999 /dev/zero | tr '\0' x; echo; } | stage;  expect "at the size limit"              0 ""
{ head -c 12000 /dev/zero | tr '\0' x; echo; } | stage;  expect "few lines, too many bytes"      1 "12001 bytes"
: | stage;                                       expect "an empty STATE"                         0 ""
lines 150 | stage
(cd sub && ../scripts/check-state-size.sh) > /dev/null 2>&1; [ $? -eq 1 ] && good=1 || good=0; result "from a subfolder" $good
expect "under literal pathspecs" 1 "150 lines" env GIT_LITERAL_PATHSPECS=1 scripts/check-state-size.sh
# A git whose blob read prints a line and then fails must not pass as "short".
real=$(command -v git)
printf '#!/bin/bash\nif [ "$1" = cat-file ]; then echo short; exit 128; fi\nexec "%s" "$@"\n' "$real" > "$tmp/bin/git"
chmod +x "$tmp/bin/git"
expect "a failed read is not short" 2 "could not read" env PATH="$tmp/bin:$PATH" scripts/check-state-size.sh
(cd "$tmp" && "$here/check-state-size.sh") > /dev/null 2>&1; [ $? -eq 2 ] && good=1 || good=0
result "outside a repository" $good

# --- The hooks
git config core.hooksPath scripts/git-hooks
warning="WARNING: docs/STATE.md"; scanned="check-secrets: clean"
commits() {  # name, command…: the warning and the scan both show, and the commit happens
  local name=$1 out got before good=0; shift; before=$(git rev-parse HEAD)
  out=$("$@" 2>&1); got=$?
  [ $got -eq 0 ] && [[ "$out" == *"$warning"* && "$out" == *"$scanned"* ]] && [ "$(git rev-parse HEAD)" != "$before" ] && good=1
  result "$name (exit $got)" $good
}
refused() {  # name, command…: the warning shows, the scanner names the file and the kind of key, nothing is committed
  local name=$1 out got before good=0; shift; before=$(git rev-parse HEAD)
  out=$("$@" 2>&1); got=$?
  [ $got -ne 0 ] && [[ "$out" == *"$warning"* && "$out" == *"leak.txt:1"* && "$out" == *"sk-api-key"* ]] \
    && [ "$(git rev-parse HEAD)" = "$before" ] && good=1
  result "$name (exit $got)" $good
}
commits "a long STATE warns and still commits" git commit -m long
lines 151 | stage; commits "also with errexit inherited" env SHELLOPTS=errexit git commit -m errexit
lines 152 | stage; commits "also under literal pathspecs" git --literal-pathspecs commit -m literal
git rm -q docs/STATE.md;                         expect "STATE deleted"                          0 ""
git reset -q --hard
printf 'key = "%s"\n' "sk""-proj-""$(printf 'a%.0s' {1..30})" > leak.txt; git add leak.txt; lines 153 | stage
refused "a key still blocks the commit" git commit -m leak
refused "also with errexit inherited" env SHELLOPTS=errexit git commit -m leak
git reset -q --hard
git checkout -q -b side HEAD~1 && lines 160 | stage && git -c core.hooksPath=/dev/null commit -qm side \
  && git checkout -q main && git checkout -q -b base2 HEAD~3 && echo x > other.txt && git add other.txt && git commit -qm other 2> /dev/null
git merge-base --is-ancestor base2 side && result "merge fixture diverges" 0
commits "a merge that commits by itself is checked" git merge --no-ff -X theirs -m merge side

# --- This test and the secret scan's, run in another repository or its hook environment, leave that repository alone —
# also when their own set-up fails, where they must stop.
if [ -z "${STATE_SIZE_TEST_NESTED:-}" ]; then
  export STATE_SIZE_TEST_NESTED=1
  outer="$tmp/outer"; mkdir "$outer" "$tmp/nogit" "$tmp/notmp" && cd "$outer" && git init -q && git config user.name outer \
    && git config user.email o@o && echo a > a && git add a && git commit -qm one && echo b > b && git add b && echo c > case.txt \
    || exit 1
  printf '#!/bin/bash\n[ "$*" = "rev-parse --local-env-vars" ] && exit 128\nexec "%s" "$@"\n' "$real" > "$tmp/nogit/git"
  printf '#!/bin/bash\nexit 1\n' > "$tmp/notmp/mktemp"
  chmod +x "$tmp/nogit/git" "$tmp/notmp/mktemp"
  look() { git rev-parse HEAD; git ls-files -s; git status --porcelain; cat .git/config; tail -n +1 ./*; }
  before=$(look)
  untouched() {  # name, "pass" or "stop", command…
    local name=$1 want=$2 got good=0; shift 2
    "$@" > /dev/null 2>&1; got=$?
    if [ "$want" = pass ]; then [ $got -eq 0 ] && good=1; else [ $got -ne 0 ] && good=1; fi
    [ "$(look)" = "$before" ] || good=0
    result "$name (exit $got)" $good
  }
  for test in test-check-state-size.sh test-check-secrets.sh; do
    untouched "$test with another index" pass env GIT_INDEX_FILE="$outer/.git/index" "$here/$test"
    untouched "$test with another repository" pass env GIT_DIR="$outer/.git" GIT_WORK_TREE="$outer" "$here/$test"
    untouched "$test stops if it cannot clear the environment" stop \
      env PATH="$tmp/nogit:$PATH" GIT_INDEX_FILE="$outer/.git/index" "$here/$test"
    untouched "$test stops without a temporary folder" stop env PATH="$tmp/notmp:$PATH" "$here/$test"
  done
fi
[ $fail -eq 0 ] && echo "all passed"; exit $fail
