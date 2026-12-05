#!/bin/bash
# After-upload sync check (testflight-release step 11; agent-skills 06). Read-only.
#
#   scripts/release-sync-check.sh <version> <build>      e.g. scripts/release-sync-check.sh 0.2.0 22
#
# Checks that the published records agree with Git, the checkouts and CI after a TestFlight upload. It reads the
# records (the release record and STATE) from origin/main — what a fresh session sees — not from the working tree, so
# run it after step 10 has pushed them. Prints one line per check (ok / WARN / FAIL), then "SYNC CHECK: clean"
# (exit 0; warnings allowed) or "SYNC CHECK: N problem(s)" (exit 1). A check it could not run (no network, `gh`
# failed) is a FAIL, never a pass.
#
# The shipped commit is read from the archive name in the record (`Stacked-<version>-<build>-<commit>.xcarchive`,
# written by scripts/testflight.sh) — never from the first SHA in the text: a record names several commits.
#
# Paths and switches for tests (scripts/test-release-sync-check.sh); the defaults are the real layout (AGENTS.md):
#   RELEASE_CHECK_REPO              a checkout of the repository to run git in (default: this script's checkout)
#   RELEASE_CHECK_REF               the published ref to read records from (default: origin/main)
#   RELEASE_CHECK_HOME              the home checkout, on a clean main (default: ~/orca/projects/Health App)
#   RELEASE_CHECK_ARCHIVE_CHECKOUT  the detached archive checkout (default: ~/orca/workspaces/Health App/release-build)
#   RELEASE_CHECK_NO_FETCH=1        do not `git fetch` first
#   RELEASE_CHECK_NO_CI=1           skip the GitHub runs (reported as a WARN, not as ok)
set -uo pipefail

usage() { echo "usage: scripts/release-sync-check.sh <version> <build>   (e.g. 0.2.0 22)" >&2; exit 2; }
[ $# -eq 2 ] || usage
version=$1; build=$2
[[ "$version" =~ ^[0-9]+(\.[0-9]+)*$ && "$build" =~ ^[0-9]+$ ]] || usage

repo=${RELEASE_CHECK_REPO:-$(cd "$(dirname "$0")/.." && git rev-parse --show-toplevel)}
ref=${RELEASE_CHECK_REF:-origin/main}
home_checkout=${RELEASE_CHECK_HOME:-$HOME/orca/projects/Health App}
archive_checkout=${RELEASE_CHECK_ARCHIVE_CHECKOUT:-$HOME/orca/workspaces/Health App/release-build}
record="work-record/release/$version-build-$build.md"
state="docs/STATE.md"
release_branch="ericlee4992/release-$version-$build"

problems=0; warnings=0
ok()   { echo "ok   $*"; }
warn() { echo "WARN $*"; warnings=$((warnings + 1)); }
fail() { echo "FAIL $*"; problems=$((problems + 1)); }
g() { git -C "$repo" "$@"; }
short() { printf '%s' "${1:0:8}"; }
# Whether a checkout has changes: only an empty result from a git that succeeded is clean (a failing `git status`
# prints nothing, and reading that as clean would be an error read as absence). Prints nothing; returns 0 clean,
# 1 changed, 2 could not check.
status_of() {  # dir, extra git-status args
  local dir=$1 out; shift
  out=$(git -C "$dir" status --porcelain "$@" 2> /dev/null) || return 2
  [ -z "$out" ]
}
finish() {
  if [ $problems -eq 0 ]; then echo "SYNC CHECK: clean ($version ($build); $warnings warning(s))"; exit 0; fi
  echo "SYNC CHECK: $problems problem(s), $warnings warning(s) — fix, push, run again"; exit 1
}

echo "Release sync check: Stacked $version ($build), records read from $ref"

# --- Git: the published ref ---------------------------------------------------------------------------------------
if [ "${RELEASE_CHECK_NO_FETCH:-}" != 1 ]; then
  g fetch -q origin 2> /dev/null || fail "could not fetch origin (offline?) — nothing below is current"
fi
ref_sha=$(g rev-parse --verify -q "$ref^{commit}") || { fail "$ref does not resolve in $repo"; finish; }

# --- The release record -------------------------------------------------------------------------------------------
if ! record_text=$(g show "$ref:$record" 2> /dev/null); then
  fail "$record is not on $ref"
  finish
fi
ok "$record is on $ref"
if grep -q "Upload succeeded" <<< "$record_text"; then ok "the record has an \"Upload succeeded\" line"
else fail "the record has no \"Upload succeeded\" line (step 10)"; fi
if grep -Eq "Verdict: clear" <<< "$record_text"; then ok "the record has the release review's \"Verdict: clear\""
else fail "the record has no release review \"Verdict: clear\" (step 6)"; fi

archives=$(grep -Eo "/[^ \`()]*Stacked-$version-$build-[0-9a-f]{7,40}\.xcarchive" <<< "$record_text" | sort -u)
shas=$(grep -Eo "Stacked-$version-$build-[0-9a-f]{7,40}\.xcarchive" <<< "$record_text" \
  | sed -E "s/^Stacked-$version-$build-([0-9a-f]+)\.xcarchive$/\1/" | sort -u)
shipped=""
if [ -z "$shas" ]; then
  fail "the record names no archive Stacked-$version-$build-<commit>.xcarchive, so the shipped commit is unknown"
elif [ "$(wc -l <<< "$shas" | tr -d ' ')" -ne 1 ]; then
  fail "the record names archives from different commits: $(tr '\n' ' ' <<< "$shas")"
elif ! shipped=$(g rev-parse --verify -q "$shas^{commit}"); then
  fail "the archive's commit $shas is not in the repository"; shipped=""
else
  ok "shipped commit (from the archive name): $(short "$shipped")"
fi

if [ -n "$shipped" ]; then
  if g merge-base --is-ancestor "$shipped" "$ref_sha"; then ok "the shipped commit is on $ref"
  else fail "the shipped commit $(short "$shipped") is not on $ref"; fi
  if g diff --quiet "$shipped" "$ref_sha" -- WorkoutTracker WorkoutTrackerWidget WorkoutTrackerWatch Config; then
    ok "app code on $ref is the shipped build's"
  else
    warn "$ref has app changes since the shipped commit — fine after later merges; at release time, STATE must not say main = this build"
  fi
fi

# --- The release branch -------------------------------------------------------------------------------------------
if remote_tip=$(g rev-parse --verify -q "refs/remotes/origin/$release_branch"); then
  if g merge-base --is-ancestor "$remote_tip" "$ref_sha"; then ok "origin/$release_branch is merged into $ref"
  else fail "origin/$release_branch has commits that are not on $ref (fast-forward main, step 10)"; fi
  if local_tip=$(g rev-parse --verify -q "refs/heads/$release_branch"); then
    if [ "$local_tip" = "$remote_tip" ]; then ok "$release_branch is pushed"
    else fail "local $release_branch ($(short "$local_tip")) differs from origin ($(short "$remote_tip")) — push it"; fi
  fi
else
  warn "no origin/$release_branch (another branch name?) — the merge into $ref is checked through the records only"
fi

# The release worktree, if it still exists, has nothing uncommitted.
if ! worktrees=$(g worktree list --porcelain 2> /dev/null); then
  fail "could not list the worktrees (git worktree list failed)"
else
  release_wt=$(awk -v b="branch refs/heads/$release_branch" '/^worktree /{wt=substr($0, 10)} $0 == b {print wt}' \
    <<< "$worktrees")
  if [ -z "$release_wt" ]; then
    ok "no worktree has $release_branch checked out (already archived)"
  elif [ ! -d "$release_wt" ]; then
    fail "the release worktree is registered but missing: $release_wt (git worktree prune, or restore it)"
  else
    status_of "$release_wt"; case $? in
      0) ok "the release worktree is clean ($release_wt)" ;;
      1) fail "the release worktree has uncommitted changes: $release_wt" ;;
      *) fail "could not read the release worktree's status: $release_wt" ;;
    esac
  fi
fi

# --- The home checkout: on main, at the published tip, clean -------------------------------------------------------
if [ ! -d "$home_checkout" ]; then
  fail "home checkout not found: $home_checkout"
else
  home_branch=$(git -C "$home_checkout" branch --show-current 2> /dev/null)
  home_head=$(git -C "$home_checkout" rev-parse HEAD 2> /dev/null) || home_head="(unreadable)"
  [ "$home_branch" = "main" ] && ok "the home checkout is on main" || fail "the home checkout is on '${home_branch:-detached}', not main"
  if [ "$home_head" = "$ref_sha" ]; then ok "the home checkout is at $ref ($(short "$ref_sha"))"
  else fail "the home checkout is at $(short "$home_head"), $ref is $(short "$ref_sha") — git merge --ff-only there"; fi
  status_of "$home_checkout"; case $? in
    0) ok "the home checkout is clean" ;;
    1) fail "the home checkout has uncommitted changes" ;;
    *) fail "could not read the home checkout's status: $home_checkout" ;;
  esac
fi

# --- The archive checkout: detached at the shipped commit, clean ---------------------------------------------------
if [ ! -d "$archive_checkout" ]; then
  fail "archive checkout not found: $archive_checkout"
else
  git -C "$archive_checkout" symbolic-ref -q HEAD > /dev/null 2>&1; case $? in
    0) fail "the archive checkout is on a branch; it stays detached" ;;
    1) ok "the archive checkout is detached" ;;
    *) fail "could not read the archive checkout's HEAD: $archive_checkout" ;;
  esac
  archive_head=$(git -C "$archive_checkout" rev-parse HEAD 2> /dev/null) || archive_head="(unreadable)"
  if [ -n "$shipped" ]; then
    if [ "$archive_head" = "$shipped" ]; then ok "the archive checkout is at the shipped commit"
    else fail "the archive checkout is at $(short "$archive_head"), the record's archive is from $(short "$shipped")"; fi
  fi
  status_of "$archive_checkout" --untracked-files=no; case $? in
    0) ok "the archive checkout has no tracked changes" ;;
    1) fail "the archive checkout has tracked changes" ;;
    *) fail "could not read the archive checkout's status: $archive_checkout" ;;
  esac
fi

# The archive itself is under /tmp: not durable, so only a warning when it is gone.
if [ -n "$archives" ]; then
  while IFS= read -r a; do
    [ -d "$a" ] && ok "the archive exists: $a" || warn "the archive named in the record is gone (/tmp is not durable): $a"
  done <<< "$archives"
fi

# --- STATE (on the published ref) ---------------------------------------------------------------------------------
if ! state_text=$(g show "$ref:$state" 2> /dev/null); then
  fail "$state is not on $ref"
else
  build_re="(\\($build\\)|[Bb]uild $build([^0-9]|\$))"
  # The Updated paragraph keeps older states after "Before that:"; only the newest part counts.
  # The paragraph wraps over several lines: join it, from "Updated " to the first blank line.
  updated=$(awk '/^Updated /{on=1} on && /^$/{exit} on{printf "%s ", $0}' <<< "$state_text" | tr -s ' \t' ' '); updated=${updated%%Before that*}
  if grep -Eq "$build_re" <<< "$updated"; then ok "STATE's Updated line (before \"Before that\") names build $build"
  else fail "STATE's Updated line does not name build $build: ${updated:0:110}…"; fi

  # The RESUME HERE section's top-level bullets, one per line.
  bullets=$(awk '/^## RESUME HERE/{on=1; next} on && /^## /{exit} on' <<< "$state_text" \
    | awk '/^- /{if (b != "") print b; b=$0; next} /^  /{b=b " " $0; next} END{if (b != "") print b}')
  if head -3 <<< "$bullets" | grep -Eq "$build_re"; then ok "one of STATE's first three RESUME HERE bullets names build $build"
  else fail "none of STATE's first three RESUME HERE bullets names build $build"; fi
  # A "waiting on the user" step for an older build that this build did not supersede.
  while IFS= read -r b; do
    grep -Eqi '^- \*\*waiting on the user' <<< "$b" || continue
    grep -Eq "$build_re" <<< "$b" && continue
    warn "STATE still has a waiting-on-the-user step that does not name build $build: ${b:0:100}…"
  done <<< "$bullets"
fi

# --- Relative links in STATE and the record resolve on the published ref ------------------------------------------
normalize() {  # a/b/../c/./d -> a/c/d
  local IFS=/ part out=()
  for part in $1; do
    case "$part" in ''|.) ;; ..) [ ${#out[@]} -gt 0 ] && unset 'out[${#out[@]}-1]' ;; *) out+=("$part") ;; esac
  done
  local joined; joined=$(printf '%s/' "${out[@]}"); printf '%s' "${joined%/}"
}
check_links() {  # file on $ref
  local file=$1 dir target path broken=0 count=0
  dir=$(dirname "$file")
  while IFS= read -r target; do
    target=${target%%#*}; target=${target%% *}
    [ -z "$target" ] && continue
    case "$target" in http:*|https:*|mailto:*) continue ;; esac
    count=$((count + 1))
    path=$(normalize "$dir/$target")
    if ! g cat-file -e "$ref:$path" 2> /dev/null; then fail "$file links to a missing path: $target"; broken=1; fi
  done < <(g show "$ref:$file" 2> /dev/null | grep -Eo '\]\([^)]+\)' | sed -E 's/^\]\(//; s/\)$//')
  [ $broken -eq 0 ] && ok "$file: all $count relative links resolve"
}
check_links "$record"
g cat-file -e "$ref:$state" 2> /dev/null && check_links "$state"

# --- GitHub runs on main: Tests and Server, at or after the shipped commit -------------------------------------------
check_runs() {  # workflow file, label
  local workflow=$1 label=$2 json id sha status conclusion running=""
  if ! json=$(cd "$repo" && gh run list --workflow "$workflow" --branch main --limit 30 \
      --json databaseId,headSha,status,conclusion 2> /dev/null); then
    fail "could not read the GitHub $label runs (gh run list failed) — check by hand"; return
  fi
  # Newest first. A run still going is reported, and the newest finished run decides.
  while IFS=$'\t' read -r id sha status conclusion; do
    [ -n "$id" ] || continue
    # Exit 1: the run is older than the shipped commit (skip). Any other failure — its commit is not in the local
    # repository (main moved after the fetch), say — means the run cannot be placed: FAIL rather than skip it and
    # let an older green run decide.
    g merge-base --is-ancestor "$shipped" "$sha" 2> /dev/null; case $? in
      0) ;;
      1) continue ;;
      *) fail "GitHub $label $id on $(short "$sha"): its commit is not in the local repository — git fetch and run again"
         return ;;
    esac
    if [ "$status" != "completed" ]; then
      [ -z "$running" ] && running="$id on $(short "$sha")" && warn "GitHub $label $running is still $status — look again"
      continue
    fi
    case "$conclusion" in
      success) ok "GitHub $label $id on $(short "$sha"): success (newest finished run)"; return ;;
      cancelled|skipped) continue ;;  # superseded by a newer push (cancel-in-progress); look further back
      *) fail "GitHub $label $id on $(short "$sha"): $conclusion — read it"; return ;;
    esac
  done < <(jq -r '.[] | [.databaseId, .headSha, .status, .conclusion] | @tsv' <<< "$json")
  [ -n "$running" ] && return  # only running runs so far: the WARN above says so
  fail "no GitHub $label run on main at or after the shipped commit $(short "$shipped")"
}
if [ "${RELEASE_CHECK_NO_CI:-}" = 1 ]; then
  warn "GitHub runs not checked (RELEASE_CHECK_NO_CI=1)"
elif [ -z "$shipped" ]; then
  fail "GitHub runs not checked: the shipped commit is unknown"
elif ! command -v gh > /dev/null || ! command -v jq > /dev/null; then
  fail "GitHub runs not checked: gh or jq is missing"
else
  check_runs tests.yml Tests
  check_runs server.yml Server
fi

finish
