#!/bin/bash
# TestFlight archive and upload (the testflight-release skill, steps 8–9).
#
#   scripts/testflight.sh archive [out-dir]   in the release-build checkout, detached at the main commit to ship
#   scripts/testflight.sh upload <archive>     upload that archive to App Store Connect
#   scripts/testflight.sh check <archive>      rerun the archive checks on an existing archive
#   scripts/testflight.sh auth                 say how archive and upload sign in (API key or the Xcode account)
#
# Why a script: the export options file used to live in /tmp and was lost twice between builds, breaking the upload.
# It is now written fresh on every upload from the team ID in Config/Local.xcconfig (gitignored — the team ID stays out
# of this public repository), so nothing has to survive between runs.
#
# Signing in (agent-skills 08): with an App Store Connect API key when one is set up — `uploadKeyId` (and the team's
# `issuerId`) in ~/.appstoreconnect/stacked.json, the key itself at ~/.appstoreconnect/private_keys/AuthKey_<id>.p8,
# readable by the user only, with the Admin role (cloud signing needs it). A key does not expire the way the Xcode
# account's session does (Apple ended that session twice in 14 hours, builds 22–23). Without `uploadKeyId`, the Xcode
# account signs in, as before. A set-up key that fails is reported (exit 3), never silently swapped for the account.
# Nothing secret is printed or put on a command line: only the key's path and IDs.
#
# Exit codes: 0 done; 1 a check or command failed; 2 Xcode is not signed in to App Store Connect (the user signs in
# at Xcode → Settings → Accounts — an agent cannot enter the password or the two-factor code), then run upload again;
# 3 the API key was refused (its role or access, or a revoked key) — the user fixes the key in App Store Connect.
set -euo pipefail

root=$(git rev-parse --show-toplevel)
cd "$root"
project=WorkoutTracker.xcodeproj
plistbuddy=/usr/libexec/PlistBuddy

die() { echo "testflight: $*" >&2; exit 1; }

# The API key set-up (overridable for the test: WT_ASC_CONFIG, WT_ASC_KEYS).
asc_config=${WT_ASC_CONFIG:-$HOME/.appstoreconnect/stacked.json}
asc_keys=${WT_ASC_KEYS:-$HOME/.appstoreconnect/private_keys}
auth_kind=account   # set by load_auth: "key" or "account"
auth_args=()        # the xcodebuild sign-in arguments for a key; empty for the account
auth_key=""
auth_issuer=""

# Reads the key set-up. The Xcode account is used only when there is no config file or it has no `uploadKeyId` at
# all; a present but wrong value (not a string, empty, malformed, an issuer with extra text), a key ID without its
# file, a symbolic link or a file others can read stops the script (codex-review-08 #1, #4) — never a quiet fallback.
load_auth() {
  auth_kind=account; auth_args=(); auth_key=""; auth_issuer=""
  local line
  # Python validates the JSON values themselves and hands Bash one checked line, so nothing can ride along.
  # Only a config that is truly absent means the account. A link to nothing (moved, an unmounted volume —
  # codex-review-08b #1) or a path the script may not look into (codex-review-08c #1) stops instead.
  line=$(python3 -E -c 'import json, os, re, sys
p = sys.argv[1]
try:
    os.lstat(p)
except FileNotFoundError:
    print("account"); sys.exit(0)
except OSError as e:
    sys.exit("cannot be looked up (" + (e.strerror or "error") + ")")
try:
    with open(p) as f:
        text = f.read()
except FileNotFoundError:
    sys.exit("is a symbolic link to a missing file")
except OSError as e:
    sys.exit("cannot be read (" + (e.strerror or "error") + ")")
try:
    d = json.loads(text)
except ValueError:
    sys.exit("is not valid JSON")
if not isinstance(d, dict):
    sys.exit("is not a JSON object")
if "uploadKeyId" not in d:
    print("account"); sys.exit(0)
key, issuer = d.get("uploadKeyId"), d.get("issuerId")
if not isinstance(key, str) or not re.fullmatch(r"[A-Z0-9]{10}", key):
    sys.exit("has an uploadKeyId that is not a 10-character key ID")
if not isinstance(issuer, str) or not re.fullmatch(r"[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}", issuer):
    sys.exit("has an issuerId that is missing or not an issuer ID")
print("key " + key + " " + issuer)' "$asc_config" 2>&1) || die "$asc_config $line"
  [ "$line" = account ] && return 0
  local key issuer
  read -r _ key issuer <<< "$line"
  auth_key=$key
  auth_issuer=$issuer
  local file="$asc_keys/AuthKey_$key.p8"
  local shown="$asc_keys/AuthKey_…${key: -4}.p8"
  [ ! -L "$file" ] || die "$shown is a symbolic link; put the key file itself there"
  [ -f "$file" ] || die "the upload key's file is missing: $shown (App Store Connect lets you download it once)"
  local mode
  mode=$(stat -f '%Lp' "$file")
  [ "$mode" = 600 ] || [ "$mode" = 400 ] || die "$shown can be read by others (mode $mode); chmod 600 it"
  auth_kind=key
  auth_args=(-authenticationKeyPath "$file" -authenticationKeyID "$key" -authenticationKeyIssuerID "$issuer")
}

# Xcode echoes its command line, key ID and issuer included, into its output: every log the script keeps and every
# excerpt it prints goes through this (codex-review-08 #2). The key ID keeps its last four characters.
mask_ids() {
  if [ "$auth_kind" = key ]; then
    # Case-insensitive (codex-review-08b #3): Xcode may print the issuer in capitals.
    # Every byte written with os.write in a loop until done: a write the disk only partly takes is retried, and the
    # retry's error ends the filter with a failure instead of a quietly cut last line (codex-review-08c #2, 08d #1 —
    # whatever the buffering; `-E` also ignores PYTHON* settings such as PYTHONUNBUFFERED).
    python3 -E -c 'import os, re, sys
key, issuer = sys.argv[1].encode(), sys.argv[2].encode()
k = re.compile(re.escape(key), re.I); i = re.compile(re.escape(issuer), re.I)
short = ("…" + sys.argv[1][-4:]).encode()
fd = sys.stdout.fileno()
def write_all(data):
    view = memoryview(data)
    while view:
        n = os.write(fd, view)
        if n <= 0:
            raise OSError(0, "no progress writing")
        view = view[n:]
try:
    for line in sys.stdin.buffer:
        write_all(i.sub(b"<issuer>", k.sub(short, line)))
except OSError as e:
    sys.stderr.write("testflight: writing the log failed: " + (e.strerror or "error") + "\n")
    sys.exit(1)' "$auth_key" "$auth_issuer"
  else
    cat
  fi
}

# Runs xcodebuild ($2…) with its output masked into the log $1, which must be writable before Xcode starts (an
# unwritable log would leave an earlier attempt's lines to be read as this one's — codex-review-08b #2). Sets
# `xcode_status`; dies when the log could not be written after Xcode started (the result is then unknown).
run_xcodebuild() {
  local log=$1; shift
  : > "$log" 2>/dev/null || die "cannot write $log; nothing was started"
  set +e
  xcodebuild "$@" 2>&1 | mask_ids > "$log"
  local statuses=("${PIPESTATUS[@]}")
  set -e
  xcode_status=${statuses[0]}
  [ "${statuses[1]}" = 0 ] || die "xcodebuild ran (exit $xcode_status) but its log $log could not be written — the result is unknown; check App Store Connect before running it again"
}

auth_summary() {
  if [ "$auth_kind" = key ]; then
    echo "the App Store Connect API key …${auth_key: -4} ($asc_config)"
  else
    echo "the Xcode account (no uploadKeyId in $asc_config)"
  fi
}

team_id() {
  local config=Config/Local.xcconfig
  [ -f "$config" ] || die "$config is missing (copy Config/Local.xcconfig.example and set WT_DEVELOPMENT_TEAM)"
  local team
  team=$(sed -n 's/^[[:space:]]*WT_DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*\([A-Z0-9]\{10\}\)[[:space:]]*$/\1/p' "$config" | tail -1)
  [ -n "$team" ] || die "no 10-character WT_DEVELOPMENT_TEAM in $config"
  echo "$team"
}

# The one value every target must share; dies if the targets disagree.
project_setting() {
  local values
  values=$(grep -o "$1 = [^;]*;" "$project/project.pbxproj" | sort -u)
  [ "$(echo "$values" | wc -l | tr -d ' ')" = 1 ] || die "$1 differs between targets: $(echo "$values" | tr '\n' ' ')"
  echo "$values" | sed "s/^$1 = //; s/;$//"
}

archive() {
  local out=${1:-}
  [ -z "$(git status --porcelain)" ] || die "the checkout has changes; archive a clean commit"
  local version build commit team
  version=$(project_setting MARKETING_VERSION)
  build=$(project_setting CURRENT_PROJECT_VERSION)
  commit=$(git rev-parse --short HEAD)
  team=$(team_id)
  out=${out:-/tmp/stacked-release-$version-$build}
  mkdir -p "$out"
  local path="$out/Stacked-$version-$build-$commit.xcarchive"
  load_auth
  echo "Archiving $version ($build) at $commit → $path (signing in with $(auth_summary))"
  # `${a[@]+"${a[@]}"}`: an empty array under `set -u` in macOS's bash 3.2.
  run_xcodebuild "$out/archive.log" -project "$project" -scheme WorkoutTracker -configuration Release \
    -destination generic/platform=iOS -archivePath "$path" -allowProvisioningUpdates ${auth_args[@]+"${auth_args[@]}"} archive
  if [ "$xcode_status" != 0 ]; then
    if [ "$auth_kind" = key ]; then key_unreadable "$out/archive.log"; key_refused "$out/archive.log" && key_failure "$out/archive.log"; fi
    grep -E "error:" "$out/archive.log" | head -10 >&2 || true
    die "archive failed — see $out/archive.log"
  fi
  grep -q "ARCHIVE SUCCEEDED" "$out/archive.log" || die "no ARCHIVE SUCCEEDED in $out/archive.log"
  check "$path"
  echo "ARCHIVE OK: $path"
}

# What must be true of a build testers install: run after every archive, and on its own (`check`).
check() {
  local path=${1:-}
  [ -n "$path" ] && [ -d "$path" ] || die "usage: scripts/testflight.sh check <path to .xcarchive>"
  local version build team
  version=$(project_setting MARKETING_VERSION)
  build=$(project_setting CURRENT_PROJECT_VERSION)
  team=$(team_id)
  local app widget server google signed production app_id widget_id
  # `|| true`: with no app, `ls` fails and `pipefail` would end the script silently, before the message below.
  app=$(ls -d "$path"/Products/Applications/*.app 2>/dev/null | head -1 || true)
  [ -d "$app" ] || die "no app in the archive"
  # The Live Activity widget must be embedded: an archive without it would install and lose the Lock Screen card.
  widget="$app/PlugIns/WorkoutTrackerWidget.appex"
  [ -d "$widget" ] || die "the widget (WorkoutTrackerWidget.appex) is missing from the archive"
  app_id=$($plistbuddy -c "Print :CFBundleIdentifier" "$app/Info.plist")
  widget_id=$($plistbuddy -c "Print :CFBundleIdentifier" "$widget/Info.plist")
  [ "$widget_id" = "$app_id.widget" ] || die "widget identifier $widget_id is not $app_id.widget"
  for bundle in "$app" "$widget"; do
    local v b
    v=$($plistbuddy -c "Print :CFBundleShortVersionString" "$bundle/Info.plist")
    b=$($plistbuddy -c "Print :CFBundleVersion" "$bundle/Info.plist")
    [ "$v" = "$version" ] && [ "$b" = "$build" ] || die "$(basename "$bundle") is $v ($b), expected $version ($build)"
    echo "  $(basename "$bundle"): $v ($b)"
  done
  # Exactly the production server Config/Shared.xcconfig names — a Local.xcconfig override (a local or staging
  # server) must never ship. xcconfig writes `//` as `/$()/`.
  production=$(sed -n 's/^[[:space:]]*WT_SERVER_URL[[:space:]]*=[[:space:]]*\(.*[^[:space:]]\)[[:space:]]*$/\1/p' \
    Config/Shared.xcconfig | tail -1 | sed 's|/\$()/|//|')
  case "$production" in https://*) ;; *) die "no https WT_SERVER_URL in Config/Shared.xcconfig" ;; esac
  server=$($plistbuddy -c "Print :WTServerURL" "$app/Info.plist" 2>/dev/null || true)
  [ "$server" = "$production" ] || die "WTServerURL is '$server', not the production server $production"
  echo "  WTServerURL: the production server"
  google=$($plistbuddy -c "Print :WTGoogleClientID" "$app/Info.plist" 2>/dev/null || true)
  [ -n "$google" ] || die "WTGoogleClientID is empty"
  echo "  WTGoogleClientID: present"
  signed=$(codesign -dv "$app" 2>&1 | sed -n 's/^TeamIdentifier=//p')
  [ "$signed" = "$team" ] || die "signed by team '$signed', expected $team"
  echo "  team: matches Config/Local.xcconfig"
}

upload() {
  local path=${1:-}
  [ -n "$path" ] && [ -d "$path" ] || die "usage: scripts/testflight.sh upload <path to .xcarchive>"
  local team scratch
  team=$(team_id)
  scratch=$(mktemp -d)
  # Expanded now: `scratch` is local and gone by the time the EXIT trap runs.
  trap "rm -rf '$scratch'" EXIT
  cat > "$scratch/UploadOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$team</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST
  plutil -lint "$scratch/UploadOptions.plist" > /dev/null || die "the generated UploadOptions.plist is not valid"
  local log
  log="$(dirname "$path")/upload.log"
  load_auth
  echo "Uploading $(basename "$path") (log: $log; signing in with $(auth_summary))"
  run_xcodebuild "$log" -exportArchive -archivePath "$path" -exportOptionsPlist "$scratch/UploadOptions.plist" \
    -exportPath "$scratch/export" -allowProvisioningUpdates ${auth_args[@]+"${auth_args[@]}"}
  local status=$xcode_status
  if [ $status -eq 0 ] && grep -q "Upload succeeded" "$log"; then
    echo "UPLOAD OK: Upload succeeded ($(date '+%Y-%m-%d %H:%M %Z'))"
    return 0
  fi
  if [ "$auth_kind" = key ]; then key_unreadable "$log"; key_refused "$log" && key_failure "$log"; fi
  if [ "$auth_kind" = account ] && grep -q "Failed to Use Accounts\|App Store Connect access for" "$log"; then
    echo "testflight: Xcode is not signed in to App Store Connect." >&2
    echo "  The user signs in at Xcode → Settings → Accounts (Apple Account, team $team), then run upload again." >&2
    exit 2
  fi
  grep -E "error" "$log" | head -10 >&2 || true
  die "upload failed (exit $status) — see $log"
}

# Xcode's words when an API key may not sign or upload (its role or access, or a revoked or wrong key).
# Only authentication-specific wording and App Store Connect's own error codes and HTTP status lines — not any line
# that happens to say "forbidden" (codex-review-08 #3).
key_refused() {
  grep -qE "Cloud signing permission error|NOT_AUTHORIZED|FORBIDDEN_ERROR|HTTP/[0-9.]+ 40[13]( |$)|status code:? ?['\"]?40[13]['\"]?([^0-9]|$)|statusCode[\"']?[:=] ?['\"]?40[13]([^0-9]|$)" "$1" \
    || grep -qiE "authentication credentials are missing or invalid|unable to authenticate( with)? (App Store Connect|the API key)" "$1"
}

# Xcode could not read the key file itself (not a key, or damaged) — a local problem, not App Store Connect refusing a
# role (codex-review-08b #4). Xcode 27's words: "Invalid authentication key credential specified (…invalidPEMDocument)".
key_unreadable() {
  grep -q "Invalid authentication key credential" "$1" || return 0
  echo "testflight: Xcode could not read the API key file AuthKey_…${auth_key: -4}.p8 (log: $1)." >&2
  echo "  It must be the .p8 file App Store Connect gave you, unchanged; download a new key if it is damaged." >&2
  exit 1
}

key_failure() {
  echo "testflight: App Store Connect refused the API key …${auth_key: -4} (log: $1)." >&2
  grep -iE "error" "$1" | head -5 >&2 || true
  echo "  The key needs the Admin role and must not be revoked (App Store Connect → Users and Access → Integrations)." >&2
  echo "  To sign in with the Xcode account instead, remove uploadKeyId from $asc_config." >&2
  exit 3
}

case "${1:-}" in
  archive) shift; archive "${1:-}" ;;
  upload) shift; upload "${1:-}" ;;
  check) shift; check "${1:-}" && echo "CHECK OK" ;;
  auth) load_auth; echo "signing in with $(auth_summary)" ;;
  *) echo "usage: scripts/testflight.sh archive [out-dir] | upload <archive> | check <archive> | auth" >&2; exit 1 ;;
esac
