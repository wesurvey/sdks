# WeSurvey iOS SDK

**English** | [简体中文](./README.zh-CN.md)

Open WeSurvey fill pages in your iOS app as a half-sheet (bottom 80% in portrait, right 50% in landscape) or full-screen modal via `WeSurvey.present`.

- **Requirements**: iOS 13+, Swift 5.7 (Objective-C supported)
- **Constraints**: Loads `https` only; pass a `UIViewController` on the main thread; uses a non-persistent `WKWebsiteDataStore`
- **Related**: [Protocol](../protocol/README.md) · [Testing & Matrix](../TESTING.md) · [Example](Examples/Host/README.md)

## Installation

### Option 1: Local package (available now)

In Xcode: **File → Add Package Dependencies…** → **Add Local…**, select `packages/sdks/ios` (contains `Package.swift`), and add **WeSurvey** to your app target.

Or add it directly in `Package.swift`:

```swift
dependencies: [
    .package(path: "path/to/packages/sdks/ios"),
]
// Add "WeSurvey" to your target dependencies
```

### Option 2: Centralized registries (Coming soon)

- **Swift Package Manager** (coming soon):

  ```swift
  dependencies: [
      .package(url: "https://github.com/wesurvey/wesurvey-ios-sdk.git", from: "0.1.0"),
  ]
  ```

- **CocoaPods** (coming soon, primarily for Flutter / RN bridges):

  ```ruby
  pod 'WeSurvey', '~> 0.1.0'
  ```

## Quick Start

### Swift

```swift
import WeSurvey

let config = WeSurveyConfiguration()
config.presentationMode = .halfSheet // or .fullScreen

do {
    let session = try WeSurvey.present(
        from: self, // UIViewController, call on main thread
        url: URL(string: "https://example.com/s2/{sid}/{hash}/")!,
        configuration: config
    ) { event in
        switch event.type {
        case "loaded": break
        case "submitted": print(event.answerHash ?? "", event.autoClose)
        case "dismissed": print(event.reason ?? "") // user | submitted | host | error
        case "failed": print(event.errorCode ?? "")
        default: break
        }
    }
    // Dismiss programmatically when needed: session.dismiss()
} catch let error as WeSurveyError {
    print(error.code) // invalid_url / unsupported_scheme / already_presented / ...
}
```

For SwiftUI, call from a `UIViewControllerRepresentable` or the current top `UIViewController`.

### Objective-C

```objc
WeSurveyConfiguration *config = [WeSurveyConfiguration new];
config.presentationMode = WeSurveyPresentationModeFullScreen;
NSError *error = nil;
WeSurveySession *session = [WeSurvey presentFrom:self
                                            url:[NSURL URLWithString:@"https://example.com/s2/{sid}/{hash}/"]
                                  configuration:config
                                        onEvent:^(WeSurveyEvent *event) {
                                            NSLog(@"%@ %@", event.type, event.payload);
                                        }
                                          error:&error];
if (error) {
    NSLog(@"%@", error.userInfo[@"code"]);
}
```

## Configuration (`WeSurveyConfiguration`)

| Property | Default | Description |
| --- | --- | --- |
| `presentationMode` | `.halfSheet` | `.halfSheet` / `.fullScreen` |
| `portraitHeightFraction` | `0.8` | Portrait half-sheet height ratio, clamped to `0.4...0.8` |
| `landscapeWidthFraction` | `0.5` | Landscape half-sheet width ratio, clamped to `0.5...0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss after submission |
| `dismissOnBackdrop` | `true` | Dismiss half-sheet on backdrop tap |
| `extraAllowedHosts` | `[]` | Additional allowed hosts |

The SDK idempotently appends `wesurvey_sdk=1`. Synchronous validation failures throw `WeSurveyError` (snake_case `code`); page load failures are delivered via the `failed` event.

## Permissions & Capabilities

Standard questions, file/photo selection, and inline video playback require no extra code configuration. If your surveys use the capabilities below, add the corresponding usage description keys to your host app's `Info.plist`:

| Survey feature | `Info.plist` key |
| --- | --- |
| Location question (GPS) | `NSLocationWhenInUseUsageDescription` |
| Camera / photo capture | `NSCameraUsageDescription` |
| Audio / video recording | `NSMicrophoneUsageDescription` |
| Photo library upload | `NSPhotoLibraryUsageDescription` |

## Running the Example & Tests

```bash
# Open the UIKit example project (WeSurvey is pre-linked locally)
open packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj

# Run SDK unit tests (check available names with xcrun simctl list devices available)
cd packages/sdks/ios
xcodebuild test -scheme WeSurvey -destination 'platform=iOS Simulator,name=iPhone 17'
```

> If Xcode reports `Missing package product 'WeSurvey'`, another open Xcode window is likely referencing the same local `packages/sdks/ios` package. Close that window, then run **File → Packages → Reset Package Caches** (or restart Xcode).
