#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mode="${1:-full}"
if [[ "$mode" != full && "$mode" != fast ]] || (( $# > 1 )); then
  echo "Usage: $0 [full|fast]" >&2
  exit 2
fi
swift scripts/check-localizations.swift
if [[ -z "${DESTINATION:-}" ]]; then
  id=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next((x["udid"] for k in sorted(d,reverse=True) for x in d[k] if x["name"].startswith("iPhone") and x.get("isAvailable") and x["state"]=="Booted"), next((x["udid"] for k in sorted(d,reverse=True) for x in d[k] if x["name"].startswith("iPhone") and x.get("isAvailable")), "")))')
  [[ -n "$id" ]] || { echo "No available iPhone simulator. Install an iOS runtime or set DESTINATION."; exit 1; }
  DESTINATION="platform=iOS Simulator,id=$id"
fi
# Compile once with the test configuration, then run the already-built suite.
# Parallel simulator workers keep every test enabled.
workers="${CHECK_WORKERS:-2}"
if [[ ! "$workers" =~ ^[1-9][0-9]*$ ]]; then
  echo "CHECK_WORKERS must be a positive integer." >&2
  exit 2
fi

common=(-project AlphaRank.xcodeproj -scheme AlphaRank -destination "$DESTINATION"
  -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES
  SWIFT_OPTIMIZATION_LEVEL=-O -enableCodeCoverage YES)
parallel=(-parallel-testing-enabled NO)
test_selection=()
result="DerivedData/AlphaRank.xcresult"
if [[ "$mode" == fast ]]; then
  # Intermediate feedback: all unit tests, including the engine, repository and renderer.
  # A full run is still required for a commit/phase checkpoint.
  workers=1
  test_selection=(-only-testing:AlphaRankTests)
  result="DerivedData/AlphaRank-fast.xcresult"
elif (( workers > 1 )); then
  parallel=(-parallel-testing-enabled YES -parallel-testing-worker-count "$workers")
fi

echo "Checking AlphaRank ($mode): $DESTINATION ($workers test worker(s))"
xcodebuild "${common[@]}" build-for-testing
rm -rf "$result"
if [[ "$mode" == full ]] && (( workers > 1 )); then
  # Apple's document picker can become disabled on cloned simulators.
  # Run that one real Files round-trip on the base simulator, then parallelize
  # every remaining test. Merge both bundles so nothing disappears from QA.
  file_picker_test="AlphaRankUITests/ResultsUITests/testBackupExportDeleteAndImport"
  files_result="DerivedData/AlphaRank-files.xcresult"
  parallel_result="DerivedData/AlphaRank-parallel.xcresult"
  rm -rf "$files_result" "$parallel_result"
  xcodebuild "${common[@]}" -parallel-testing-enabled NO -only-testing:"$file_picker_test" \
    -resultBundlePath "$files_result" test-without-building
  xcodebuild "${common[@]}" "${parallel[@]}" -skip-testing:"$file_picker_test" \
    -resultBundlePath "$parallel_result" test-without-building
  xcrun xcresulttool merge --output-path "$result" "$files_result" "$parallel_result"
else
  xcodebuild "${common[@]}" "${parallel[@]}" ${test_selection[@]+"${test_selection[@]}"} \
    -resultBundlePath "$result" test-without-building
fi
