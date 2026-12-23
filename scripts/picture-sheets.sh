#!/bin/bash
# Writes the overview sheets of the picture catalogue (drawn by the app's own renderer in the simulator).
# Usage: scripts/picture-sheets.sh <target folder>
set -eu
[ $# -eq 1 ] || { echo "usage: $0 <target folder>" >&2; exit 2; }
mkdir -p "$1"
out="$(cd "$1" && pwd)"
cd "$(dirname "$0")/.."
SPARSAM="${SPARSAM:-$HOME/Development/orchestrator/tools/sparsam}"
[ -x "$SPARSAM" ] || SPARSAM=""
DEST="${EINGELAUFEN_DEST:-platform=iOS Simulator,name=Eingelaufen iPhone}"
xcodegen generate --quiet
TEST_RUNNER_PICTURE_SHEET_DIR="$out" $SPARSAM xcodebuild test -project Eingelaufen.xcodeproj -scheme Eingelaufen \
  -destination "$DEST" -derivedDataPath "${DERIVED_DATA:-build/DerivedData}" -collect-test-diagnostics never \
  -only-testing:EingelaufenTests/PictureSheetTests CODE_SIGNING_ALLOWED=NO 2>&1 \
  | grep -E "error:|Executed [0-9]+ tests|TEST (SUCCEEDED|FAILED)" | cut -c1-220 | sort -u
status=${PIPESTATUS[0]}
ls "$out"
exit "$status"
