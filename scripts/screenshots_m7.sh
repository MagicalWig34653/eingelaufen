#!/bin/bash
# Bildfolge M7 (Live Activity) hell und dunkel nach docs/screenshots/m7: vorher, während (Mitteilungszentrale mit Live
# Activity), nachher, dazu Abbruch über den Posteingang. Simulator „Eingelaufen iPhone“ muss existieren.
# Nutzung: python3 -I ~/Development/orchestrator/tools/sim-sperre.py -- scripts/screenshots_m7.sh
set -euo pipefail
cd "$(dirname "$0")/.."
SPARSAM="${SPARSAM:-$HOME/Development/orchestrator/tools/sparsam}"
[ -x "$SPARSAM" ] || SPARSAM=""
NAME="${EINGELAUFEN_SIM:-Eingelaufen iPhone}"
UDID=$(xcrun simctl list devices | grep "$NAME (" | head -1 | sed 's/.*(\([0-9A-F-]\{36\}\)).*/\1/')
xcrun simctl boot "$UDID" 2>/dev/null || true
OUT="$PWD/docs/screenshots/m7"; mkdir -p "$OUT"
xcodegen generate --quiet
status=0
for tag in light dark; do
  xcrun simctl ui "$UDID" appearance "$tag"; xcrun simctl ui "$UDID" content_size large
  if ! TEST_RUNNER_SCREENSHOT_DIR="$OUT" TEST_RUNNER_SCREENSHOT_TAG="$tag" $SPARSAM xcodebuild test \
    -project Eingelaufen.xcodeproj -scheme Eingelaufen -destination "id=$UDID" -derivedDataPath build/DerivedData \
    -collect-test-diagnostics never \
    -only-testing:EingelaufenUITests/LiveActivityUITests/testLiveActivityAppearsAndConfirmBooksAndEndsIt \
    -only-testing:EingelaufenUITests/LiveActivityUITests/testTappingOpensTheInboxAndDismissingThereEndsIt \
    CODE_SIGNING_ALLOWED=NO 2>&1 | grep -E "error:|✘|TEST (SUCCEEDED|FAILED)"; then status=1; fi
done
xcrun simctl ui "$UDID" appearance light
exit $status
