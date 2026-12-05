#!/bin/bash
# Test for scripts/release-sync-check.sh (agent-skills 06). Each case builds a small fixture — a bare "origin", a home
# checkout on main, a detached archive checkout, a release record and a STATE — changes one thing, and checks the exit
# code and the message. GitHub runs are not checked here (RELEASE_CHECK_NO_CI=1); the real run covers them.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
check="$here/release-sync-check.sh"
root=$(mktemp -d); trap 'rm -rf "$root"' EXIT
fail=0
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

state_ok() {
  cat <<'MD'
# Current project state

Updated **2026-12-04: [0.2.0 (22)](../work-record/release/0.2.0-build-22.md) was uploaded.** Before that: build 21.

## RESUME HERE (2026-12-04)

- **Waiting on the user — build 22:** Gate S, then Developer.
- **Uploaded 2026-12-04 19:08 EST — [0.2.0 (22)](../work-record/release/0.2.0-build-22.md)**, archive under /tmp.
- **Done:** the ticket.

## Older
MD
}

record_ok() {  # $1 = shipped commit (short)
  cat <<MD
# Release — Stacked 0.2.0 (22)

Last build: [0.2.0 (21)](0.2.0-build-21.md) from \`aaaaaaa\`. State: [STATE](../../docs/STATE.md).

## Build and upload
- Release review: on \`bbbbbbb\` — **Verdict: clear**.
- Archive: **ARCHIVE OK** (\`$root/case/tmp/Stacked-0.2.0-22-$1.xcarchive\`).
- **Upload succeeded 2026-12-04 19:08 EST** (exit 0).
MD
}

# Builds $root/case: origin.git, home (main), archive (detached at the shipped commit). The callbacks may change the
# records before they are pushed: edit_state, edit_record (files in $PWD = home).
build_fixture() {
  rm -rf "$root/case"; mkdir -p "$root/case/tmp"; cd "$root/case" || exit 1
  git init -q --bare -b main origin.git
  git clone -q origin.git home 2> /dev/null && cd home || exit 1
  git checkout -q -b main 2> /dev/null
  mkdir -p WorkoutTracker docs work-record/release
  echo "app" > WorkoutTracker/App.swift
  git add -A && git commit -qm app
  shipped=$(git rev-parse HEAD); short=${shipped:0:8}
  mkdir -p "$root/case/tmp/Stacked-0.2.0-22-$short.xcarchive"
  echo "21" > work-record/release/0.2.0-build-21.md
  state_ok > docs/STATE.md
  record_ok "$short" > work-record/release/0.2.0-build-22.md
  edit_state; edit_record
  git add -A && git commit -qm records && git push -q origin main 2> /dev/null
  git clone -q ../origin.git ../archive 2> /dev/null && git -C ../archive checkout -q --detach "$shipped"
}
edit_state() { :; }
edit_record() { :; }

run_check() {
  RELEASE_CHECK_REPO="$root/case/home" RELEASE_CHECK_HOME="$root/case/home" \
    RELEASE_CHECK_ARCHIVE_CHECKOUT="$root/case/archive" RELEASE_CHECK_NO_CI=1 "$check" 0.2.0 22 2>&1
}

expect() {  # name, expected exit, expected text in the output
  local name=$1 want=$2 text=$3 out got
  out=$(run_check); got=$?
  if [[ $got -eq $want && "$out" == *"$text"* ]]; then echo "ok   $name"
  else echo "FAIL $name (exit $got, want $want; wanted: $text)"; sed 's/^/     | /' <<< "$out" | grep -E 'FAIL|WARN|SYNC'; fail=1; fi
  edit_state() { :; }; edit_record() { :; }
}

build_fixture
expect "clean release" 0 "SYNC CHECK: clean"

edit_state() { sed -i '' 's/(22)/(21)/g; s/build 22/build 21/g' docs/STATE.md; }
build_fixture
expect "STATE still names build 21" 1 "STATE's Updated line does not name build 22"

edit_state() { sed -i '' 's/(22)/(21)/g; s/build 22/build 21/g' docs/STATE.md; }
build_fixture
expect "RESUME HERE still names build 21" 1 "none of STATE's first three RESUME HERE bullets names build 22"

edit_state() { sed -i '' 's/^Updated .*/Updated **2026-12-04: build 21 uploaded.** Before that: 0.2.0 (22)./' docs/STATE.md; }
build_fixture
expect "build 22 only in the older part of Updated" 1 "STATE's Updated line does not name build 22"

edit_state() { sed -i '' 's/^Updated .*/Updated **2026-12-04: a task is in progress; the newest upload is\
still 0.2.0 (22).** Before that: build 21./' docs/STATE.md; }
build_fixture
expect "build 22 on the Updated paragraph's second line" 0 "STATE's Updated line (before \"Before that\") names build 22"

edit_state() { sed -i '' 's/^Updated .*/Updated **2026-12-04: a task is in progress.**\
Before that: 0.2.0 (22)./' docs/STATE.md; }
build_fixture
expect "build 22 only after a wrapped \"Before that\"" 1 "STATE's Updated line does not name build 22"

edit_state() { sed -i '' 's/^Updated .*/Updated **2026-12-04: a task is in progress.** Before \
that: 0.2.0 (22)./' docs/STATE.md; }
build_fixture
expect "build 22 only after \"Before\" + trailing space + wrap" 1 "STATE's Updated line does not name build 22"

edit_state() { printf '%s\n' '/^- \*\*Done/a' '- **Waiting on the user — build 21:** add 21 to Developer.' . w q | ed -s docs/STATE.md; }
build_fixture
expect "an older waiting-on-the-user step is a warning" 0 "waiting-on-the-user step that does not name build 22"

edit_record() { sed -i '' '/Upload succeeded/d' work-record/release/0.2.0-build-22.md; }
build_fixture
expect "no upload line" 1 'no "Upload succeeded" line'

edit_record() { sed -i '' '/Verdict: clear/d' work-record/release/0.2.0-build-22.md; }
build_fixture
expect "no release review verdict" 1 'no release review "Verdict: clear"'

edit_record() { echo "- First try: \`/tmp/x/Stacked-0.2.0-22-1234567.xcarchive\`" >> work-record/release/0.2.0-build-22.md; }
build_fixture
expect "archives from two commits" 1 "archives from different commits"

edit_record() { sed -i '' 's/Stacked-0\.2\.0-22-[0-9a-f]*\.xcarchive/Stacked.xcarchive/' work-record/release/0.2.0-build-22.md; }
build_fixture
expect "no archive name" 1 "the shipped commit is unknown"

edit_record() { echo "See [the ticket](../missing/01.md#top)." >> work-record/release/0.2.0-build-22.md; }
build_fixture
expect "broken link in the record" 1 "links to a missing path: ../missing/01.md"

build_fixture
git -C "$root/case/archive" checkout -q --detach HEAD~0 && git -C "$root/case/archive" checkout -q main 2> /dev/null
expect "archive checkout on a branch" 1 "the archive checkout is on a branch"

build_fixture
git -C "$root/case/archive" checkout -q --detach origin/main
expect "archive checkout at another commit" 1 "the archive checkout is at"

build_fixture
echo "dirty" >> "$root/case/home/docs/STATE.md"
expect "home checkout dirty" 1 "the home checkout has uncommitted changes"

build_fixture
git clone -q "$root/case/origin.git" "$root/case/other" 2> /dev/null
(cd "$root/case/other" && echo more >> docs/STATE.md && git commit -qam more && git push -q origin main 2> /dev/null)
expect "home checkout behind origin/main" 1 "the home checkout is at"

build_fixture
(cd "$root/case/home" && git checkout -q -b ericlee4992/release-0.2.0-22 && echo x > extra.md && git add extra.md \
  && git commit -qm extra && git push -q origin ericlee4992/release-0.2.0-22 2> /dev/null && git checkout -q main)
expect "release branch not merged" 1 "has commits that are not on origin/main"

build_fixture
(cd "$root/case/home" && echo "changed" > WorkoutTracker/App.swift && git commit -qam later && git push -q origin main 2> /dev/null)
expect "app code changed after the shipped commit is a warning" 0 "app changes since the shipped commit"

# A check that cannot run is a FAIL, never a pass (codex-review-06 #3).
build_fixture
echo broken > "$root/case/home/.git/index"
expect "home checkout status unreadable" 1 "could not read the home checkout's status"

build_fixture
echo broken > "$root/case/archive/.git/index"
expect "archive checkout status unreadable" 1 "could not read the archive checkout's status"

build_fixture
git -C "$root/case/home" worktree add -q -b ericlee4992/release-0.2.0-22 "$root/case/rel" 2> /dev/null
rm -rf "$root/case/rel"
expect "release worktree registered but missing" 1 "the release worktree is registered but missing"

# GitHub runs, through a stub `gh` that prints $STUB_GH_JSON (or fails), for both workflows (codex-review-06 #4).
mkdir -p "$root/bin"
cat > "$root/bin/gh" <<'SH'
#!/bin/bash
[ "${STUB_GH_FAIL:-}" = 1 ] && { echo "gh: network down" >&2; exit 1; }
printf '%s\n' "$STUB_GH_JSON"
SH
chmod +x "$root/bin/gh"
run_ci() {  # name, expected exit, expected text, runs JSON ({sha} = the shipped commit, {tip} = origin/main)
  local json=${4//\{sha\}/$shipped}; json=${json//\{tip\}/$(git -C "$root/case/home" rev-parse HEAD)}
  local out got
  out=$(PATH="$root/bin:$PATH" STUB_GH_JSON="$json" STUB_GH_FAIL="${STUB_GH_FAIL:-}" RELEASE_CHECK_REPO="$root/case/home" \
    RELEASE_CHECK_HOME="$root/case/home" RELEASE_CHECK_ARCHIVE_CHECKOUT="$root/case/archive" "$check" 0.2.0 22 2>&1)
  got=$?
  if [[ $got -eq $2 && "$out" == *"$3"* ]]; then echo "ok   $1"
  else echo "FAIL $1 (exit $got, want $2; wanted: $3)"; sed 's/^/     | /' <<< "$out" | grep -E 'FAIL|WARN|SYNC|GitHub'; fail=1; fi
}
run_() { printf '{"databaseId":%s,"headSha":"%s","status":"%s","conclusion":"%s"}' "$@"; }
build_fixture
run_ci "CI: newest finished run green" 0 "GitHub Tests 2 on" "[$(run_ 2 {tip} completed success),$(run_ 1 {sha} completed failure)]"
run_ci "CI: newest run failed" 1 "GitHub Tests 2 on" "[$(run_ 2 {tip} completed failure),$(run_ 1 {sha} completed success)]"
run_ci "CI: newest run's commit unknown locally" 1 "its commit is not in the local repository" \
  "[$(run_ 3 aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa completed failure),$(run_ 2 {tip} completed success)]"
run_ci "CI: running, older green" 0 "is still in_progress" "[$(run_ 2 {tip} in_progress ''),$(run_ 1 {sha} completed success)]"
run_ci "CI: cancelled, older green" 0 "GitHub Tests 1 on" "[$(run_ 2 {tip} completed cancelled),$(run_ 1 {sha} completed success)]"
run_ci "CI: no runs" 1 "no GitHub Tests run on main" "[]"
STUB_GH_FAIL=1 run_ci "CI: gh fails" 1 "could not read the GitHub Tests runs" "[]"

rm -rf "$root/case/tmp"/*.xcarchive 2> /dev/null
build_fixture; rm -rf "$root/case/tmp/Stacked-0.2.0-22-"*
expect "archive gone from /tmp is a warning" 0 "the archive named in the record is gone"

exit $fail
