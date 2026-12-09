# Beep iOS (Beep Up)

Native SwiftUI client that pairs as a Beep `kind=ios` channel and delivers alerts via APNs / iOS system notifications.

## Requirements

- Xcode 16+ / iOS 17+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Generate & run

```bash
cp apps/ios/Signing.xcconfig.example apps/ios/Signing.xcconfig
# set DEVELOPMENT_TEAM in Signing.xcconfig for device builds
./scripts/ios-xcodegen.sh
open apps/ios/Beep.xcodeproj
```

Default API base: `https://beep.yuler.cc` (Mode B same-origin `/api/v1`). Override in Settings for self-hosted.

## Pairing

1. Tap **Pair with Beep** — the app shows a user code and opens `/device/channel`.
2. Sign in on the web, verify the code, optionally rename the device, approve.
3. App stores the channel token in Keychain, requests notification permission, and registers the APNs device token.

## TestFlight

See `.github/workflows/ios-release.yml` and `./scripts/setup-testflight.sh`.
Copy `.env.ios.example` to `.env.ios` (gitignored), then run `./scripts/setup-testflight.sh check`.
Bundle ID: `cc.yuler.beep`.
