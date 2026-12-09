# Beep iOS (Beep Up)

Native SwiftUI client that pairs as a Beep `kind=ios` channel and delivers alerts via APNs / iOS system notifications.

## Requirements

- Xcode 26+ / iOS 26+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Generate & run

```bash
cp apps/ios/Signing.xcconfig.example apps/ios/Signing.xcconfig
# set DEVELOPMENT_TEAM in Signing.xcconfig for device builds
./scripts/ios-xcodegen.sh
open apps/ios/Beep.xcodeproj
```

Default API base: `https://beep.yuler.cc` (Mode B same-origin `/api/v1`). For self-hosted, change it on the login screen under **Advanced**. While logged in, Settings shows the server read-only; log out to change it.

UI follows [`prototypes/ios`](../../prototypes/ios/README.md): a single home screen with no tab bar, deliveries grouped by beep, and Liquid Glass only on system layers.

## Pairing

1. Tap **Log in / pair this iPhone**. The app opens `/device/channel` with the code pre-filled; **Copy link** gives the same URL for a computer that is already signed in.
2. Sign in on the web, verify the code, optionally rename the device, approve. The app polls while waiting and again when it returns to the foreground.
3. App stores the channel token in Keychain, requests notification permission, and registers the APNs device token.

Read and deleted state is stored only on this device. Deliveries received before pairing count as read. A 401 from any endpoint clears the token and returns to the login screen.

## TestFlight

See `.github/workflows/ios-release.yml` and `./scripts/setup-testflight.sh`.
Copy `.env.ios.example` to `.env.ios` (gitignored), then run `./scripts/setup-testflight.sh check`.
Bundle ID: `cc.yuler.beep`.
