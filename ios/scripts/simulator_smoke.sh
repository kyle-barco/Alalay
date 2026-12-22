#!/bin/bash
#
# Starts a built app on an iPhone simulator and checks that it really runs:
# the process stays alive, the encrypted database is created, and a
# screenshot and the log are saved. Needs a Mac with Xcode; CI runs it in
# .github/workflows/ios-smoke.yml.
#
#   flutter build ios --simulator --debug     # NOT --no-codesign, see below
#   bash ios/scripts/simulator_smoke.sh [output-folder]
#
# The build must be signed "to run locally" (Flutter's default for the
# simulator; needs no Apple account). With --no-codesign the app may have no
# Keychain access, and then it cannot create its database key at startup.

set -euo pipefail

BUNDLE_ID="com.alalayai.alalay"
APP="build/ios/iphonesimulator/Runner.app"
OUT="${1:-build/ios-smoke}"
mkdir -p "${OUT}"

UDID="$(xcrun simctl list devices available -j | jq -r '
  [.devices | to_entries[] | select(.key | contains("SimRuntime.iOS")) | .value[]
   | select(.name | startswith("iPhone"))] | last | .udid // empty')"
if [ -z "${UDID}" ]; then
  echo "error: no iPhone simulator is installed" >&2
  exit 1
fi
echo "Simulator: $(xcrun simctl list devices | grep "${UDID}" | head -1)"

xcrun simctl bootstatus "${UDID}" -b
xcrun simctl install "${UDID}" "${APP}"

xcrun simctl spawn "${UDID}" log stream --level debug \
  --predicate 'process == "Runner"' > "${OUT}/app.log" 2>&1 &
LOG_PID=$!
trap 'kill "${LOG_PID}" 2>/dev/null || true' EXIT

# "com.alalayai.alalay: 12345"
APP_PID="$(xcrun simctl launch "${UDID}" "${BUNDLE_ID}" | awk '{print $NF}')"
echo "Launched, pid ${APP_PID}"

# The first start of a debug build is slow: wait for the database, up to 2
# minutes, then let the first screen settle.
DATA="$(xcrun simctl get_app_container "${UDID}" "${BUNDLE_ID}" data)"
DB=""
for _ in $(seq 1 24); do
  sleep 5
  DB="$(find "${DATA}" -name alalay.db -size +0 | head -1)"
  [ -n "${DB}" ] && break
done
sleep 15

# Saved before the checks, so a failed run still shows what was on screen.
xcrun simctl io "${UDID}" screenshot "${OUT}/first-screen.png"

FAILED=0
check() { # check <ok: 0 or 1> <message>
  if [ "$1" = 0 ]; then echo "PASS: $2"; else echo "FAIL: $2"; FAILED=1; fi
}

kill -0 "${APP_PID}" 2>/dev/null && R=0 || R=1
check "${R}" "the app is still running"

[ -n "${DB}" ] && R=0 || R=1
check "${R}" "alalay.db was created"

if [ -n "${DB}" ]; then
  # Plain SQLite files start with this text; SQLCipher files do not.
  [ "$(head -c 15 "${DB}" | tr -d '\0')" != "SQLite format 3" ] && R=0 || R=1
  check "${R}" "alalay.db is encrypted"
fi

# Only a hint: a missing line could also mean the log was not captured.
grep -qE "Startup failed|NOT encrypted" "${OUT}/app.log" && R=1 || R=0
check "${R}" "no startup or encryption error in the log"

grep -F "[alalay]" "${OUT}/app.log" | tail -40 || echo "(no app log lines captured)"
exit "${FAILED}"
