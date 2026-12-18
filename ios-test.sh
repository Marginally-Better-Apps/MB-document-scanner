#!/usr/bin/env bash
# Gala Engine gate: run the unit tests on a temporary iPhone simulator.
set -euo pipefail

: "${GALA_BUILD_DIR:?Gala build directory is required}"
DERIVED_DATA="$GALA_BUILD_DIR/TestDerivedData"
SIMULATOR_CONFIG="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
for runtime, devices in json.load(sys.stdin)["devices"].items():
    if ".iOS-" not in runtime:
        continue
    for device in devices:
        if device["name"].startswith("iPhone") and device.get("deviceTypeIdentifier"):
            print(device["deviceTypeIdentifier"], runtime)
            sys.exit(0)
sys.exit("No available iPhone simulator runtime")
')"
read -r SIMULATOR_TYPE SIMULATOR_RUNTIME <<< "$SIMULATOR_CONFIG"
SIMULATOR_ID="$(xcrun simctl create "Gala MB-Document-Scanner $$" "$SIMULATOR_TYPE" "$SIMULATOR_RUNTIME")"
cleanup() {
  status=$?
  trap - EXIT
  xcrun simctl shutdown "$SIMULATOR_ID" >/dev/null 2>&1 || true
  xcrun simctl delete "$SIMULATOR_ID" >/dev/null 2>&1 || true
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

xcodebuild -quiet \
  -project MBDocumentScanner.xcodeproj -scheme MBDocumentScanner \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
  -derivedDataPath "$DERIVED_DATA" -packageCachePath "$GALA_BUILD_DIR/SwiftPM" \
  test
