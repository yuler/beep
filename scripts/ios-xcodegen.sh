#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/ios-lib.sh"
if [[ ! -f "$IOS_DIR/Signing.xcconfig" ]]; then
  cp "$IOS_DIR/Signing.xcconfig.example" "$IOS_DIR/Signing.xcconfig"
fi
generate_xcode_project
echo "Generated $IOS_PROJECT (version $APP_VERSION build $APP_BUILD)"
