#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../example"
logs="${RUNNER_TEMP:-$(mktemp -d)}"
echo "Simulator logs: $logs"

# Select only iPhone simulators, preferring a booted phone on the newest iOS.
xcrun simctl list devices available -j > "$logs/native-example-simulators.log"
read -r udid state model < <(python3 - "$logs/native-example-simulators.log" <<'PY'
import json
import sys

with open(sys.argv[1]) as source:
    devices = json.load(source)["devices"]
runtimes = sorted(
    (key for key in devices if ".iOS-" in key),
    key=lambda key: tuple(map(int, key.split(".iOS-")[1].split("-"))),
    reverse=True,
)
for runtime in runtimes:
    phones = [device for device in devices[runtime]
              if device["isAvailable"] and device["name"].startswith("iPhone")]
    if phones:
        phone = next((p for p in phones if p["state"] == "Booted"), phones[0])
        version = runtime.split(".iOS-")[1]
        print(phone["udid"], phone["state"], phone["name"], "iOS", version.replace("-", "."))
        break
else:
    raise SystemExit("No available iPhone Simulator. Install an iOS runtime in Xcode.")
PY
)
echo "Testing on $model ($udid)"
if [[ "${1:-}" == --boot-for-ci ]]; then
  echo "INTEGRATION_DEVICE=$udid" >> "${GITHUB_ENV:?Expected a GitHub Actions runner}"
  xcrun simctl bootstatus "$udid" -b 2>&1 | tee "$logs/native-example-boot.log"
  exit 0
fi

if [[ "$state" == Shutdown ]]; then
  trap 'xcrun simctl shutdown "$udid" || true' EXIT
fi
xcrun simctl bootstatus "$udid" -b

# Regenerate the example's normal entry point before RunnerTests. A previous
# flutter test invocation may have left a temporary test listener as the target.
export FLUTTER_SWIFT_PACKAGE_MANAGER=false
flutter build ios --simulator --debug --config-only
xcodebuild test -workspace ios/Runner.xcworkspace -scheme Runner -configuration Debug \
  -destination "platform=iOS Simulator,id=$udid" -parallel-testing-enabled NO \
  -only-testing:RunnerTests \
  -resultBundlePath "$logs/native-example-lifecycle.xcresult" \
  > "$logs/native-example-lifecycle.log" 2>&1 || {
    tail -n 150 "$logs/native-example-lifecycle.log"
    exit 1
  }
tail -n 40 "$logs/native-example-lifecycle.log"

flutter test --no-pub -d "$udid" --reporter expanded integration_test/plugin_integration_test.dart \
  2>&1 | tee "$logs/native-example-integration.log"
