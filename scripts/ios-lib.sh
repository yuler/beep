#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IOS_DIR="$ROOT/apps/ios"
IOS_PROJECT="$IOS_DIR/Beep.xcodeproj"
IOS_SCHEME="Beep"
export ROOT IOS_DIR IOS_PROJECT IOS_SCHEME

load_app_version() {
  APP_VERSION="$("$ROOT/scripts/resolve-ios-version.sh")"
  if [[ ! "$APP_VERSION" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+) ]]; then
    echo "Invalid resolved version: $APP_VERSION (expected X.Y.Z)" >&2
    return 1
  fi
  local major="${BASH_REMATCH[1]}"
  local minor="${BASH_REMATCH[2]}"
  local patch="${BASH_REMATCH[3]}"
  # major*1e6 + minor*1e3 + patch keeps CFBundleVersion monotonic under frequent
  # auto-patch releases (patch can exceed 99 within a minor line).
  APP_BUILD=$(( 10#$major * 1000000 + 10#$minor * 1000 + 10#$patch ))
  [[ "$APP_BUILD" -lt 1 ]] && APP_BUILD=1
  export APP_VERSION APP_BUILD
}

generate_xcode_project() {
  load_app_version
  export APP_VERSION APP_BUILD
  xcodegen generate --spec "$IOS_DIR/project.yml" --project "$IOS_DIR/"
}
