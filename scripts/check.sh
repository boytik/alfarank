#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift scripts/check-localizations.swift
if [[ -z "${DESTINATION:-}" ]]; then
  id=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next((x["udid"] for k in sorted(d,reverse=True) for x in d[k] if x["name"].startswith("iPhone") and x.get("isAvailable") and x["state"]=="Booted"), next((x["udid"] for k in sorted(d,reverse=True) for x in d[k] if x["name"].startswith("iPhone") and x.get("isAvailable")), "")))')
  [[ -n "$id" ]] || { echo "No available iPhone simulator. Install an iOS runtime or set DESTINATION."; exit 1; }
  DESTINATION="platform=iOS Simulator,id=$id"
fi
xcodebuild -project AlphaRank.xcodeproj -scheme AlphaRank -destination "$DESTINATION" -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO build

rm -rf DerivedData/AlphaRank.xcresult
xcodebuild -project AlphaRank.xcodeproj -scheme AlphaRank -destination "$DESTINATION" -derivedDataPath DerivedData -parallel-testing-enabled NO -enableCodeCoverage YES -resultBundlePath DerivedData/AlphaRank.xcresult CODE_SIGNING_ALLOWED=NO SWIFT_OPTIMIZATION_LEVEL=-O test
