# WeSurvey Flutter Plugin

**English** | [简体中文](./README.zh-CN.md)

Thin wrapper around the native iOS and Android SDKs — no extra WebView layer.

- **Requirements**: Flutter ≥ 3.16, Dart 3; iOS 13+, Android minSdk 21 (**no Web / desktop support**)
- **Distribution**: Use a local `path` dependency for now; pub.dev distribution is **Coming soon** (published versions depend on the published native `WeSurvey` / `cn.wesurvey:app-sdk` `0.1.0` artifacts)
- **Related**: [Protocol](../protocol/README.md) · [Testing & Matrix](../TESTING.md) · [Example](example/README.md)

## Installation

### Option 1: Local path (available now)

Host `pubspec.yaml`:

```yaml
dependencies:
  wesurvey:
    path: ../path/to/packages/sdks/flutter
```

```bash
flutter pub get
```

### Option 2: pub.dev (Coming soon)

```yaml
dependencies:
  wesurvey: ^0.1.0
```

```bash
flutter pub get
```

Keep `<uses-permission android:name="android.permission.INTERNET" />` in your Android host manifest (no need to separately `include` the native `app-sdk` module).

## Quick Start

```dart
import 'package:flutter/services.dart';
import 'package:wesurvey/wesurvey.dart';

try {
  final session = await WeSurvey.present(
    url: 'https://example.com/s2/{sid}/{hash}/',
    configuration: const WeSurveyConfiguration(
      presentationMode: WeSurveyPresentationMode.halfSheet, // or fullScreen
    ),
    onEvent: (event) {
      // event.type: loaded | submitted | dismissed | failed
      // event.answerHash / event.autoClose / event.payload
    },
  );
  // Dismiss programmatically when needed: await session.dismiss();
} on PlatformException catch (error) {
  // error.code: invalid_url / unsupported_scheme / already_presented / ...
}
```

## Configuration (`WeSurveyConfiguration`)

| Parameter | Default | Description |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` / `fullScreen` |
| `portraitHeightFraction` | `0.8` | Portrait half-sheet height ratio, clamped to `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | Landscape half-sheet width ratio, clamped to `0.5..0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss after submission |
| `dismissOnBackdrop` | `true` | Dismiss half-sheet on backdrop tap |
| `extraAllowedHosts` | `[]` | Additional allowed hosts |

Accepts `https` only and idempotently appends `wesurvey_sdk=1`.

## Permissions & Capabilities

The plugin does **not** inject sensitive permissions. Standard questions, file uploads, and video fullscreen work out of the box. Only add the entries below if your surveys use those features:

- **Android** (`android/app/src/main/AndroidManifest.xml`): `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` (location question), `CAMERA` (H5 WebRTC capture), `RECORD_AUDIO` (H5 audio capture). The SDK automatically requests them at runtime when declared.
- **iOS** (`ios/Runner/Info.plist`): `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`.

See the [Android README](../android/README.md) and [iOS README](../ios/README.md) for details.

## Running the Example & Tests

```bash
# Start an iOS or Android simulator/emulator first, then run the example
cd packages/sdks/flutter/example
flutter pub get
flutter run -d iPhone    # or -d android

# Run plugin unit tests
cd packages/sdks/flutter
flutter test
```

See [example/README.md](example/README.md) for detailed steps.
