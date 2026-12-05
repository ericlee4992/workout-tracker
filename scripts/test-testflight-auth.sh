#!/bin/bash
# Test for scripts/testflight.sh's sign-in (agent-skills 08). Each case copies the script into a throwaway repository
# with a fake team ID, points it at a throwaway key set-up (WT_ASC_CONFIG, WT_ASC_KEYS), and puts a stub `xcodebuild`
# first on PATH that records its arguments and prints a chosen log. Nothing reaches Apple; no real key is read.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root=$(mktemp -d); trap 'rm -rf "$root"' EXIT
fail=0
key=ABCDE12345
issuer=69a6de70-03db-47e3-e053-5b8c7c11a4d1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

# A repository with the script and a Local.xcconfig, a key set-up, and the xcodebuild stub.
setup() {  # $1 = case name; sets: repo, asc, bin
  local dir="$root/$1"
  repo="$dir/repo"; asc="$dir/asc"; bin="$dir/bin"
  mkdir -p "$repo/scripts" "$repo/Config" "$asc/private_keys" "$bin"
  cp "$here/testflight.sh" "$repo/scripts/"
  echo "WT_DEVELOPMENT_TEAM = TEAM123456" > "$repo/Config/Local.xcconfig"
  git -C "$repo" init -q && git -C "$repo" add -A && git -C "$repo" commit -qm fixture
  mkdir -p "$dir/Stacked.xcarchive"
  cat > "$bin/xcodebuild" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" > "$STUB_ARGS"
cat "$STUB_LOG"
exit "${STUB_EXIT:-0}"
STUB
  chmod +x "$bin/xcodebuild"
  export STUB_ARGS="$dir/args" STUB_LOG="$dir/log" STUB_EXIT=0
  echo "** EXPORT SUCCEEDED **" > "$STUB_LOG"; echo "Upload succeeded." >> "$STUB_LOG"
}

config() { printf '%s' "$1" > "$asc/stacked.json"; }
keyfile() { echo "-----BEGIN PRIVATE KEY-----" > "$asc/private_keys/AuthKey_$key.p8"; chmod "${1:-600}" "$asc/private_keys/AuthKey_$key.p8"; }

run() {  # testflight.sh with the case's set-up; output in $out, exit in $status
  out=$(cd "$repo" && PATH="$bin:$PATH" WT_ASC_CONFIG="$asc/stacked.json" WT_ASC_KEYS="$asc/private_keys" \
    scripts/testflight.sh "$@" 2>&1); status=$?
}

expect() {  # $1 name, $2 exit, $3 text the output must contain
  if [ "$status" = "$2" ] && [[ "$out" == *"$3"* ]]; then echo "ok   $1"
  else echo "FAIL $1 — exit $status (want $2); output: $out"; fail=1; fi
}

args_have() {  # $1 name, $2 yes|no — the stub saw the key arguments
  local seen=no
  grep -qx -- "-authenticationKeyID" "$STUB_ARGS" 2>/dev/null && seen=yes
  if [ "$seen" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1 — key arguments passed: $seen (want $2)"; fail=1; fi
}

# 1. No set-up at all: the Xcode account, as before.
setup no-config
run auth; expect "no config → the Xcode account" 0 "the Xcode account"
run upload "$root/no-config/Stacked.xcarchive"; expect "no config → upload OK" 0 "UPLOAD OK"
args_have "no config → no key arguments" no

# 2. A config without uploadKeyId (the feedback script's): the account.
setup no-upload-key
config "{\"keyId\":\"ZZZZZ99999\",\"issuerId\":\"$issuer\",\"appId\":\"1\"}"
run auth; expect "no uploadKeyId → the Xcode account" 0 "the Xcode account"

# 3. A key set up: archive and upload pass it; the summary shows only its last four characters.
setup key
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
run auth; expect "key → the API key" 0 "API key …2345"
[[ "$out" != *"$issuer"* ]] && echo "ok   the issuer ID is never printed" || { echo "FAIL the issuer ID was printed"; fail=1; }
run upload "$root/key/Stacked.xcarchive"; expect "key → upload OK" 0 "UPLOAD OK"
args_have "key → upload passes the key arguments" yes
grep -qx -- "$repo/../asc/private_keys/AuthKey_$key.p8" "$STUB_ARGS" || grep -q "AuthKey_$key.p8" "$STUB_ARGS" \
  && echo "ok   key → the key's path is passed" || { echo "FAIL the key's path was not passed"; fail=1; }

# 4. A refused key: exit 3, never the account's exit 2, and no fallback.
setup refused
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'error: exportArchive Cloud signing permission error\nerror: exportArchive No signing certificate "iOS Distribution" found\n' > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/refused/Stacked.xcarchive"; expect "refused key → exit 3" 3 "refused the API key"
printf 'Error: The request returned status code 401\n' > "$STUB_LOG"
STUB_EXIT=1 run upload "$root/refused/Stacked.xcarchive"; expect "401 → exit 3" 3 "refused the API key"

# 5. The account's own failure still exits 2 (no key set up).
setup account-expired
printf 'error: exportArchive App Store Connect access for "TEAM123456" is required\n' > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/account-expired/Stacked.xcarchive"; expect "account expired → exit 2" 2 "not signed in"

# 6. Half-done set-ups stop instead of quietly using the account.
setup missing-file
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"
run auth; expect "key ID without its file → exit 1" 1 "file is missing"
setup open-file
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 644
run auth; expect "key file readable by others → exit 1" 1 "can be read by others"
setup bad-id
config "{\"uploadKeyId\":\"abc\",\"issuerId\":\"$issuer\"}"
run auth; expect "bad key ID → exit 1" 1 "not a 10-character key ID"
setup no-issuer
config "{\"uploadKeyId\":\"$key\"}"; keyfile 600
run auth; expect "missing issuer → exit 1" 1 "issuerId"
setup bad-json
config "{not json"
run auth; expect "bad JSON → exit 1" 1 "not a JSON object"
setup not-object
config "[1,2]"
run auth; expect "JSON that is not an object → exit 1" 1 "not a JSON object"

# 7. A failure that is not about the key (with a key set up) is an ordinary failure, not exit 3.
setup other-failure
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'error: exportArchive The archive is invalid (build 1403)\n' > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/other-failure/Stacked.xcarchive"; expect "other failure → exit 1" 1 "upload failed"

[ "$fail" = 0 ] && echo "ALL OK" || { echo "FAILURES"; exit 1; }
