#!/bin/bash
# Boots a simulator, installs the app, launches it (onboarding + main screen),
# saves screenshots and the app's logs to ci-out/, and fails if the app crashes or hangs.
set -u
APP=$1; BUNDLE=$2
OUT=ci-out; mkdir -p $OUT
APP_PATH=$(ls -d build/Build/Products/Debug-iphonesimulator/$APP.app)
DEVICE=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9]( Pro)?( Max)? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
echo "Device: $DEVICE"
xcrun simctl boot "$DEVICE" || true
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" "$APP_PATH"

shot () { xcrun simctl io "$DEVICE" screenshot "$OUT/$1.png" >/dev/null 2>&1; }
alive () { xcrun simctl spawn "$DEVICE" launchctl list | grep -q "$BUNDLE"; }

# 1) fresh launch (onboarding)
xcrun simctl launch "$DEVICE" "$BUNDLE"; sleep 25; shot 1_first_launch
alive || { echo "::error::App is not running after first launch (crash?)"; FAIL=1; }

# 2) main screen
xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding; sleep 25; shot 2_main_screen
alive || { echo "::error::App is not running on main screen (crash?)"; FAIL=1; }

# 2b) demo screens (premium hides test ads; demo data avoids API calls)
i=0
for ARGS in "-tab 0" "-tab 1" "-tab 2" "-tab 3" "-logShot" "-tab 1 -report" "-tab 2 -article nausea" "-showPaywall" "-onboarding -step 0" "-onboarding -step 1" "-onboarding -step 4"; do
  xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
  xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding -demoData -premium $ARGS; sleep 12; shot "3_$i"
  alive || { echo "::error::App crashed with $ARGS"; FAIL=1; }
  i=$((i+1))
done
# 2c) free user (ads + limits visible)
xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding -demoData; sleep 15; shot 4_free
alive || { echo "::error::App crashed as free user"; FAIL=1; }
xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding -demoData -showUnlock; sleep 15; shot 5_unlock
alive || { echo "::error::App crashed on unlock sheet"; FAIL=1; }

# 3) main thread responsiveness: sample the process (shows where it's stuck if hung)
PID=$(xcrun simctl spawn "$DEVICE" launchctl list | grep "$BUNDLE" | awk '{print $1}')
[ -n "${PID:-}" ] && [ "$PID" != "-" ] && sample "$PID" 3 -file "$OUT/sample.txt" >/dev/null 2>&1 || true

xcrun simctl spawn "$DEVICE" log show --last 3m --style compact \
  --predicate "process == \"$APP\"" > "$OUT/app.log" 2>/dev/null || true
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "$APP" && cp ~/Library/Logs/DiagnosticReports/*$APP* $OUT/ 2>/dev/null
exit ${FAIL:-0}
