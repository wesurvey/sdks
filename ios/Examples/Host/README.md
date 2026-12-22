# WeSurvey iOS Example

**English** | [简体中文](./README.zh-CN.md)

Single-screen UIKit example app (locally linked to `WeSurvey` in `packages/sdks/ios` via SPM) with a URL input, `fullScreen` toggle, Present, Dismiss, and event log.

## Getting Started

1. Install [Xcode](https://developer.apple.com/xcode/), accept the license on first launch, and install an iOS Simulator runtime.
2. Open the project:

   ```bash
   open packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj
   ```

3. Select an **iPhone Simulator** (e.g. iPhone 17) and press `⌘R` to run (configure your signing team for physical devices).

CLI build and unit tests (check available simulator names with `xcrun simctl list devices available`):

```bash
# Build the Example
cd packages/sdks/ios/Examples/Host
xcodebuild -scheme WeSurveyExample -destination 'platform=iOS Simulator,name=iPhone 17' build

# Run SDK unit tests
cd packages/sdks/ios
xcodebuild test -scheme WeSurvey -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Manual Test Steps

1. Enter an `https` fill page URL (e.g. `https://<host>/s2/{sid}/{hash}/`; no need to add `wesurvey_sdk=1`).
2. Turn off `fullScreen` and tap **Present**: portrait sheet covers ~80% height from the bottom.
3. Rotate with `⌘←` / `⌘→` while in half-sheet mode: landscape sheet covers ~50% width from the right.
4. Turn on `fullScreen` and tap **Present**: fills the entire screen.
5. Submit a normal survey: log prints `submitted`, the sheet closes, and `dismissed` is logged (lottery / external-link end pages stay open).
6. Tap **Present** again while already presented: log prints `already_presented`.
7. Enter `http://example.com` and tap **Present**: log prints `unsupported_scheme`.
8. Tap **Dismiss** or the half-sheet backdrop: log prints `dismissed`.

## Troubleshooting

- **`Missing package product 'WeSurvey'`**: The same local Swift Package directory cannot be opened in two Xcode windows at once. If another Xcode window references `packages/sdks/ios`, close it and run **File → Packages → Reset Package Caches** (or press `⌘Q` and restart Xcode).
- **Package resolution failed**: Verify `packages/sdks/ios/Package.swift` exists; do not copy `Examples/Host/` out on its own.
- **Reset example**: This directory is committed in full; run `git checkout -- packages/sdks/ios/Examples/Host` to revert local breakage.
