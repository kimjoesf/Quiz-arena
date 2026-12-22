#!/usr/bin/env bash
# Automated test runner for Quiz Arena (CSE 431 / CSE 442).
# Runs static analysis, all unit & widget tests, and (when an Android device
# or emulator is connected and --device is passed) installs the debug APK via
# adb and runs a launch smoke check. All output is written to a log file.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/test_logs"
mkdir -p "$LOG_DIR"
STAMP="$(date +%Y%m%d_%H%M%S)"
LOG_FILE="$LOG_DIR/test_run_${STAMP}.log"

RUN_DEVICE=false
if [[ "${1:-}" == "--device" ]]; then
  RUN_DEVICE=true
fi

ADB_BIN="$(command -v adb || true)"
if [[ -z "$ADB_BIN" && -x "$HOME/Android/Sdk/platform-tools/adb" ]]; then
  ADB_BIN="$HOME/Android/Sdk/platform-tools/adb"
fi

log() {
  echo "[$(date +%H:%M:%S)] $*" | tee -a "$LOG_FILE"
}

cd "$ROOT_DIR"
log "=== Quiz Arena automated test run ($STAMP) ==="

log "Step 1/3: flutter pub get"
flutter pub get 2>&1 | tee -a "$LOG_FILE"

log "Step 2/3: flutter analyze --no-fatal-infos"
flutter analyze --no-fatal-infos 2>&1 | tee -a "$LOG_FILE"

log "Step 3/3: flutter test"
flutter test --reporter expanded 2>&1 | tee -a "$LOG_FILE"

if [[ "$RUN_DEVICE" == true ]]; then
  if [[ -z "$ADB_BIN" ]]; then
    log "ERROR: --device requested but adb was not found in PATH or \$HOME/Android/Sdk/platform-tools."
    exit 1
  fi
  DEVICE_ID="$("$ADB_BIN" devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
  if [[ -z "$DEVICE_ID" ]]; then
    log "ERROR: --device requested but no authorized Android device or emulator is connected."
    exit 1
  fi

  log "Device detected: $DEVICE_ID — building debug APK"
  flutter build apk --debug --android-skip-build-dependency-validation 2>&1 | tee -a "$LOG_FILE"

  APK_PATH="$ROOT_DIR/build/app/outputs/flutter-apk/app-debug.apk"
  log "Installing $APK_PATH onto $DEVICE_ID via adb"
  "$ADB_BIN" -s "$DEVICE_ID" install -r "$APK_PATH" 2>&1 | tee -a "$LOG_FILE"

  log "Launching Quiz Arena on $DEVICE_ID"
  "$ADB_BIN" -s "$DEVICE_ID" shell am start -n com.quizarena.quiz_arena/.MainActivity 2>&1 | tee -a "$LOG_FILE"
  sleep 3
  "$ADB_BIN" -s "$DEVICE_ID" logcat -d -t 50 | grep -iE "quiz_arena|flutter|FATAL|AndroidRuntime" >> "$LOG_FILE" || true
fi

log "=== DONE. Full log saved to $LOG_FILE ==="
