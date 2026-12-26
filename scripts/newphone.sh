#!/bin/bash
# Move to a new iPhone in the simulator, invented data only (docs/REVIEW.md section 8):
# the exclusion test, then an old phone and a new one that holds what a device backup brings back, in light and dark,
# then the app's own export and import around an uninstall.
# Usage: scripts/newphone.sh <simulator udid> <output folder>
# On a Mac with other simulator users run it inside tools/sim-sperre.py.
set -euo pipefail
cd "$(dirname "$0")/.."
device="$1"
out="$(mkdir -p "$2" && cd "$2" && pwd)"
dd="${DERIVED_DATA:-build/DerivedData}"
app=de.linolaske.eingelaufen
SPARSAM="${SPARSAM:-$HOME/Development/orchestrator/tools/sparsam}"
[ -x "$SPARSAM" ] || SPARSAM=""

run() {
  TEST_RUNNER_NEWPHONE=1 TEST_RUNNER_SCREENSHOT_DIR="$out" $SPARSAM xcodebuild test -project Eingelaufen.xcodeproj \
    -scheme Eingelaufen -destination "id=$device" -derivedDataPath "$dd" \
    -collect-test-diagnostics never -parallel-testing-enabled NO "$@" CODE_SIGNING_ALLOWED=NO
}
remove() { xcrun simctl uninstall "$device" "$app"; }
container() { xcrun simctl get_app_container "$device" "$app" data; }

xcodegen generate --quiet
xcrun simctl bootstatus "$device" -b
xcrun simctl spawn "$device" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true
run -only-testing:EingelaufenTests/BackupExclusionTests

for appearance in light dark; do
  remove
  # The appearance the test sets itself does not take on a fresh runner simulator; set it for the whole simulator.
  xcrun simctl ui "$device" appearance "$appearance"
  TEST_RUNNER_SCREENSHOT_TAG="$appearance" run -only-testing:EingelaufenUITests/NewPhoneUITests/testOldPhoneWithData
  # What a device backup holds: the app's files, without caches, temporary files and anything flagged as excluded.
  backup="$(mktemp -d)"
  data="$(container)"
  (cd "$data" && find Library Documents \( -xattrname com.apple.metadata:com_apple_backup_excludeItem -o -path Library/Caches \) \
    -prune -o -type f -print) > "$out/in-backup-$appearance.txt"
  grep -q "Library/Application Support/Eingelaufen.store" "$out/in-backup-$appearance.txt"
  (cd "$data" && tar -cf - -T "$out/in-backup-$appearance.txt") | tar -xf - -C "$backup"
  remove
  xcrun simctl install "$device" "$dd/Build/Products/Debug-iphonesimulator/Eingelaufen.app"
  cp -R "$backup/." "$(container)/"
  rm -rf "$backup"
  TEST_RUNNER_SCREENSHOT_TAG="$appearance" run -only-testing:EingelaufenUITests/NewPhoneUITests/testNewPhoneFromBackup
done
xcrun simctl ui "$device" appearance light

remove
# The first save dialog on a fresh runner simulator sometimes never appears: the export is retried once.
run -only-testing:EingelaufenUITests/NewPhoneUITests/testOldPhoneExports -retry-tests-on-failure -test-iterations 2
remove
run -only-testing:EingelaufenUITests/NewPhoneUITests/testNewPhoneImports
