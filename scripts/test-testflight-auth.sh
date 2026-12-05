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
  mkdir -p "$repo/WorkoutTracker.xcodeproj"
  printf 'MARKETING_VERSION = 0.2.0;\nCURRENT_PROJECT_VERSION = 99;\n' > "$repo/WorkoutTracker.xcodeproj/project.pbxproj"
  git -C "$repo" init -q && git -C "$repo" add -A && git -C "$repo" commit -qm fixture
  mkdir -p "$dir/Stacked.xcarchive"
  cat > "$bin/xcodebuild" <<'STUB'
#!/bin/bash
printf '%s\n' "$@" > "$STUB_ARGS"
echo "Command line invocation: xcodebuild $*"   # Xcode prints this; the key ID and issuer are in it
# An archive run makes its .xcarchive folder, so the script's archive check runs next (and fails: no app inside).
if [ "${!#}" = archive ]; then prev=""; for a in "$@"; do [ "$prev" = -archivePath ] && mkdir -p "$a"; prev=$a; done; fi
cat "$STUB_LOG"
exit "${STUB_EXIT:-0}"
STUB
  chmod +x "$bin/xcodebuild"
  export STUB_ARGS="$dir/args" STUB_LOG="$dir/log" STUB_EXIT=0
  echo "** EXPORT SUCCEEDED **" > "$STUB_LOG"; echo "Upload succeeded." >> "$STUB_LOG"
}

config() { printf '%s' "$1" > "$asc/stacked.json"; }
keyfile() { echo "-----BEGIN PRIVATE KEY-----" > "$asc/private_keys/AuthKey_$key.p8"; chmod "${1:-600}" "$asc/private_keys/AuthKey_$key.p8"; }

run() {  # testflight.sh with the case's set-up; output in $out, exit in $status. A fresh capture every run, so a
        # check cannot pass on an earlier call's arguments (codex-review-08b #5).
  rm -f "$STUB_ARGS"
  out=$(cd "$repo" && PATH="$bin:$PATH" WT_ASC_CONFIG="$asc/stacked.json" WT_ASC_KEYS="$asc/private_keys" \
    scripts/testflight.sh "$@" 2>&1); status=$?
}

expect() {  # $1 name, $2 exit, $3 text the output must contain
  if [ "$status" = "$2" ] && [[ "$out" == *"$3"* ]]; then echo "ok   $1"
  else echo "FAIL $1 — exit $status (want $2); output: $out"; fail=1; fi
}

args_have() {  # $1 name, $2 yes|no — the stub saw any key argument
  local seen=no
  grep -qE -- "^-authentication(KeyPath|KeyID|KeyIssuerID)$" "$STUB_ARGS" 2>/dev/null && seen=yes
  if [ "$seen" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1 — key arguments passed: $seen (want $2)"; fail=1; fi
}

pair() {  # $1 flag, $2 value: the stub saw exactly that value right after that flag (once)
  [ -f "$STUB_ARGS" ] || return 1
  awk -v f="$1" -v v="$2" 'prev == f { if ($0 == v) ok++; else bad++ } { prev = $0 } END { exit !(ok == 1 && !bad) }' "$STUB_ARGS"
}

pairs_ok() {  # $1 name — all three flag/value pairs, exactly (codex-review-08 #5)
  if pair -authenticationKeyPath "$asc/private_keys/AuthKey_$key.p8" && pair -authenticationKeyID "$key" \
     && pair -authenticationKeyIssuerID "$issuer"; then echo "ok   $1"
  else echo "FAIL $1 — the stub saw: $(tr '\n' ' ' < "$STUB_ARGS")"; fail=1; fi
}

no_ids() {  # $1 name, $2 file — it exists and holds neither the full key ID nor the issuer, in any case (codex-review-08 #2)
  local upper; upper=$(echo "$issuer" | tr a-f A-F)
  if [ -s "$2" ] && ! grep -qi -e "$key" -e "$issuer" "$2" \
     && [[ "$out" != *"$key"* && "$out" != *"$issuer"* && "$out" != *"$upper"* ]]; then echo "ok   $1"
  else echo "FAIL $1 — a full ID in $2 or the output"; fail=1; fi
}

# 1. No set-up at all: the Xcode account, as before.
setup no-config
run auth; expect "no config → the Xcode account" 0 "the Xcode account"
run upload "$root/no-config/Stacked.xcarchive"; expect "no config → upload OK" 0 "UPLOAD OK"
args_have "no config → upload passes no key argument" no
printf '** ARCHIVE SUCCEEDED **\n' > "$STUB_LOG"
run archive "$root/no-config/out"
expect "no config → archive ran xcodebuild, then its check" 1 "no app in the archive"
[ -f "$STUB_ARGS" ] && args_have "no config → archive passes no key argument" no || { echo "FAIL archive never called xcodebuild"; fail=1; }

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
pairs_ok "key → upload passes the exact key path, ID and issuer"
no_ids "key → the kept upload log and output carry no full ID" "$root/key/upload.log"
grep -q "…2345" "$root/key/upload.log" && echo "ok   key → the log shows the masked key ID" || { echo "FAIL no masked key ID in the log"; fail=1; }
# Archive: the stub's "ARCHIVE SUCCEEDED" gets past xcodebuild; the archive check then fails (the stub made no app),
# after the arguments are recorded.
printf '** ARCHIVE SUCCEEDED **\n' > "$STUB_LOG"
run archive "$root/key/out"
expect "key → archive ran xcodebuild, then its check" 1 "no app in the archive"
pairs_ok "key → archive passes the exact key path, ID and issuer"
no_ids "key → the kept archive log carries no full ID" "$root/key/out/archive.log"

# 4. A refused key: exit 3, never the account's exit 2, and no fallback.
setup refused
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'error: exportArchive Cloud signing permission error\nerror: exportArchive No signing certificate "iOS Distribution" found\n' > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/refused/Stacked.xcarchive"; expect "refused key → exit 3" 3 "refused the API key"
no_ids "refused key → the log and the excerpts carry no full ID" "$root/refused/upload.log"
printf 'Error: The request returned status code 401\n' > "$STUB_LOG"
STUB_EXIT=1 run upload "$root/refused/Stacked.xcarchive"; expect "status code 401 → exit 3" 3 "refused the API key"
printf '< HTTP/1.1 401 Unauthorized\n' > "$STUB_LOG"
STUB_EXIT=1 run upload "$root/refused/Stacked.xcarchive"; expect "HTTP/1.1 401 → exit 3" 3 "refused the API key"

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
for value in 1234567890 null '""' '"ABCDE1234"'; do
  setup "bad-value-$RANDOM"
  config "{\"uploadKeyId\":$value,\"issuerId\":\"$issuer\"}"; keyfile 600
  run auth; expect "uploadKeyId $value → exit 1, not the account" 1 "not a 10-character key ID"
done
setup issuer-newline
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\\nextra\"}"; keyfile 600
run auth; expect "issuer with a newline and more → exit 1" 1 "not an issuer ID"
setup issuer-number
config "{\"uploadKeyId\":\"$key\",\"issuerId\":5}"; keyfile 600
run auth; expect "issuer not a string → exit 1" 1 "not an issuer ID"
setup symlink
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"
echo key > "$asc/real.p8"; chmod 600 "$asc/real.p8"; ln -s "$asc/real.p8" "$asc/private_keys/AuthKey_$key.p8"
run auth; expect "a symbolic link → exit 1" 1 "symbolic link"
setup masked-errors
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 644
run auth; [[ "$out" != *"$key"* ]] && echo "ok   the wrapper's own errors mask the key ID" || { echo "FAIL the key ID in an error: $out"; fail=1; }
setup bad-json
config "{not json"
run auth; expect "bad JSON → exit 1" 1 "not valid JSON"
setup not-object
config "[1,2]"
run auth; expect "JSON that is not an object → exit 1" 1 "not a JSON object"

# 7. A failure that is not about the key (with a key set up) is an ordinary failure, not exit 3.
setup other-failure
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'error: exportArchive The archive is invalid (build 1403)\n' > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/other-failure/Stacked.xcarchive"; expect "other failure → exit 1" 1 "upload failed"
printf "error: cannot find 'Forbidden' in scope\n" > "$STUB_LOG"
STUB_EXIT=65 run upload "$root/other-failure/Stacked.xcarchive"; expect "a compiler error saying Forbidden → exit 1" 1 "upload failed"

# 8. Round-2 cases (codex-review-08b).
setup broken-link
ln -s "$asc/nowhere.json" "$asc/stacked.json"
run auth; expect "a config link to nothing → exit 1, not the account" 1 "symbolic link to a missing file"

setup unwritable-log
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
echo "Upload succeeded (an earlier attempt)" > "$root/unwritable-log/upload.log"; chmod 444 "$root/unwritable-log/upload.log"
run upload "$root/unwritable-log/Stacked.xcarchive"; expect "an unwritable log → exit 1" 1 "nothing was started"
[ ! -f "$STUB_ARGS" ] && echo "ok   an unwritable log → xcodebuild never started" || { echo "FAIL xcodebuild started"; fail=1; }

setup upper-issuer
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'error: issuer %s refused: Cloud signing permission error\n' "$(echo "$issuer" | tr a-f A-F)" > "$STUB_LOG"
STUB_EXIT=70 run upload "$root/upper-issuer/Stacked.xcarchive"; expect "issuer in capitals → still exit 3" 3 "refused the API key"
no_ids "issuer in capitals → masked in the log and the excerpt" "$root/upper-issuer/upload.log"

setup quoted-403
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf "error: The request failed with HTTP status code '403'.\n" > "$STUB_LOG"
STUB_EXIT=1 run upload "$root/quoted-403/Stacked.xcarchive"; expect "status code '403' → exit 3" 3 "refused the API key"

setup bad-pem
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
printf 'xcodebuild: error: Invalid authentication key credential specified (CryptoKit.CryptoKitASN1Error.invalidPEMDocument).\n' > "$STUB_LOG"
STUB_EXIT=78 run upload "$root/bad-pem/Stacked.xcarchive"; expect "an unreadable key file → exit 1, not a refusal" 1 "could not read the API key file"
STUB_EXIT=78 run archive "$root/bad-pem/out"; expect "an unreadable key file (archive) → exit 1" 1 "could not read the API key file"

# 9. Round-3 cases (codex-review-08c).
setup no-search
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
chmod 000 "$asc"
run auth; expect "a config the script may not look up → exit 1, not the account" 1 "cannot be looked up"
chmod 700 "$asc"

setup short-write
config "{\"uploadKeyId\":\"$key\",\"issuerId\":\"$issuer\"}"; keyfile 600
{ head -c 3000 /dev/zero | tr '\0' 'x'; printf ' Upload succeeded.\n'; } > "$STUB_LOG"
# A 2 KB file-size limit (bash counts 1024-byte blocks) falls inside the last line, which ends "Upload succeeded.": the
# disk takes only part of that write (the failure an unbuffered writer let pass silently).
for unbuffered in "" 1; do  # also with PYTHONUNBUFFERED set in the environment (codex-review-08d #1)
  out=$(cd "$repo" && ulimit -f 2 && PATH="$bin:$PATH" WT_ASC_CONFIG="$asc/stacked.json" WT_ASC_KEYS="$asc/private_keys" \
    PYTHONUNBUFFERED=$unbuffered scripts/testflight.sh upload "$root/short-write/Stacked.xcarchive" 2>&1); status=$?
  expect "a log cut short after Xcode ran (PYTHONUNBUFFERED='$unbuffered') → exit 1, the result unknown" 1 "check App Store Connect"
done
# The control: under the same limit, a log that fits ends in its success line and uploads OK.
printf 'Upload succeeded.\n' > "$STUB_LOG"
out=$(cd "$repo" && ulimit -f 2 && PATH="$bin:$PATH" WT_ASC_CONFIG="$asc/stacked.json" WT_ASC_KEYS="$asc/private_keys" \
  PYTHONUNBUFFERED=1 scripts/testflight.sh upload "$root/short-write/Stacked.xcarchive" 2>&1); status=$?
expect "a log that fits under the same limit → upload OK" 0 "UPLOAD OK"

[ "$fail" = 0 ] && echo "ALL OK" || { echo "FAILURES"; exit 1; }
