#!/bin/bash
# Pictures of assignment, history, settings and the Live Activity in the track design: light, dark, largest text.
# Usage: scripts/screenshots_design3.sh   (simulator "Eingelaufen iPhone" must exist)
set -eu
cd "$(dirname "$0")/.."
SPARSAM="${SPARSAM:-$HOME/Development/orchestrator/tools/sparsam}"
[ -x "$SPARSAM" ] || SPARSAM=""
NAME="${EINGELAUFEN_SIM:-Eingelaufen iPhone}"
UDID=$(xcrun simctl list devices | grep "$NAME (" | head -1 | sed 's/.*(\([0-9A-F-]\{36\}\)).*/\1/')
xcrun simctl boot "$UDID" 2>/dev/null || true
OUT="${SCREENSHOT_OUT:-$PWD/docs/screenshots/design3}"; mkdir -p "$OUT"
xcodegen generate --quiet
run() { # tag content_size tests...
  tag="$1"; size="$2"; shift 2
  xcrun simctl ui "$UDID" content_size "$size"
  TEST_RUNNER_SCREENSHOT_DIR="$OUT" TEST_RUNNER_SCREENSHOT_TAG="$tag" $SPARSAM xcodebuild test \
    -project Eingelaufen.xcodeproj -scheme Eingelaufen -destination "id=$UDID" -derivedDataPath build/DerivedData \
    -collect-test-diagnostics never -parallel-testing-enabled NO "$@" CODE_SIGNING_ALLOWED=NO 2>&1 \
    | grep -E "AUDIT|error:|TEST (SUCCEEDED|FAILED)"
}
pictures="-only-testing:EingelaufenUITests/DesignScreensUITests/testScreens"
activity="-only-testing:EingelaufenUITests/LiveActivityUITests/testLiveActivityAppearsAndConfirmBooksAndEndsIt"
run light large $pictures $activity
run dark large $pictures $activity
run xxl accessibility-extra-extra-extra-large $pictures $activity
xcrun simctl ui "$UDID" content_size large
