#!/usr/bin/env bash
# Runs inside the emulator job once the emulator is booted.
# Usage: run_emulator_drive.sh PROFILE_NAME
set -uo pipefail
profile="${1:?profile name}"
true
adb devices -l
adb logcat -c || true
flutter drive \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/screens_test.dart \
  --dart-define=PROFILE="$profile" \
  -d emulator-5554
code=$?
mkdir -p logs
adb logcat -d > logs/logcat.txt 2>&1 || true
exit $code
