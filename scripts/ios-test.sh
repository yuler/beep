#!/usr/bin/env bash
# Run Beep iOS unit tests on an available standard iPhone Simulator.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=scripts/lib/ui.sh
source "$ROOT_DIR/scripts/lib/ui.sh"
# shellcheck source=scripts/ios-lib.sh
source "$ROOT_DIR/scripts/ios-lib.sh"

if [[ "$(uname -s)" != "Darwin" ]]; then
  ui_err "ios:test requires macOS with Xcode installed."
  exit 1
fi

"$ROOT_DIR/scripts/ios-xcodegen.sh"

IFS=$'\t' read -r SIM_ID SIM_NAME SIM_RUNTIME < <(
  xcrun simctl list devices available -j | python3 -c '
import json, re, sys
data = json.load(sys.stdin)
candidates = []
for rt_key, devices in data.get("devices", {}).items():
    if "SimRuntime.iOS" not in rt_key:
        continue
    rt_suffix = rt_key.split("SimRuntime.iOS", 1)[-1]
    is_base_runtime = int(bool(re.fullmatch(r"-\d+(?:-\d+)*", rt_suffix)))
    for idx, dev in enumerate(devices):
        if not dev.get("isAvailable"):
            continue
        name = dev.get("name", "")
        if "iPhone" not in name:
            continue
        if any(bad in name for bad in ("Duo", "Fold")):
            continue
        is_standard = int(bool(re.fullmatch(r"iPhone \d+(?: Pro(?: Max)?|e)?", name)))
        candidates.append(((is_base_runtime, is_standard, -idx), dev["udid"], name, rt_key))
if not candidates:
    sys.exit(1)
candidates.sort(key=lambda item: item[0], reverse=True)
_, udid, name, rt_key = candidates[0]
print(f"{udid}\t{name}\t{rt_key}")
'
)

ui_step "Running iOS unit tests on ${SIM_NAME} (${SIM_ID}, ${SIM_RUNTIME})"
xcrun simctl boot "$SIM_ID" >/dev/null 2>&1 || true

xcodebuild test \
  -project "$IOS_PROJECT" \
  -scheme "$IOS_SCHEME" \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$SIM_ID" \
  -derivedDataPath "$IOS_DIR/.build/dd" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO
