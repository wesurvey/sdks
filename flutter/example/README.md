# WeSurvey Flutter Example

**English** | [简体中文](./README.zh-CN.md)

Single-screen Flutter example app (with `ios/` and `android/`), depending on this repository's plugin via `wesurvey: path: ../`, with a URL input, `fullScreen` toggle, Present, Dismiss, and event log.

> Supports **iOS / Android only** (no macOS desktop or Chrome Web).

## Getting Started

1. Install Flutter (≥ 3.16) plus Xcode or Android Studio, and confirm `flutter doctor` shows no errors for your target platform.
2. Start a simulator/emulator first (otherwise `flutter run` reports `No supported devices`):

   ```bash
   open -a Simulator                          # iOS
   flutter emulators --launch Pixel_8_API_34  # Android (API 34 recommended; avoid Pixel 6 Pro API 32)
   flutter devices                            # Verify iPhone or Android appears
   ```

3. Run:

   ```bash
   cd packages/sdks/flutter/example
   flutter pub get
   flutter run -d iPhone    # iOS
   # or
   flutter run -d android   # Android
   ```

On macOS, if Android reports `Unable to locate a Java Runtime`, set:

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
```

## Manual Test Steps

1. Enter an `https` fill page URL (e.g. `https://<host>/s2/{sid}/{hash}/`; no need to add `wesurvey_sdk=1`).
2. Turn off `fullScreen` and tap **Present**: portrait sheet covers ~80% height from the bottom.
3. Rotate the simulator/emulator while in half-sheet mode: landscape sheet covers ~50% width from the right.
4. Turn on `fullScreen` and tap **Present**: fills the entire screen.
5. Submit a normal survey: log prints `submitted`, the sheet closes, and `dismissed` is logged (lottery / external-link end pages stay open).
6. Tap **Present** again while already presented: log prints `already_presented` (`PlatformException`).
7. Enter `http://example.com` and tap **Present**: log prints `unsupported_scheme`.
8. Tap **Dismiss** or the half-sheet backdrop: log prints `dismissed`.

## Troubleshooting

- **`No supported devices connected`**: Start an iOS or Android simulator/emulator and confirm it appears in `flutter devices`. Do not pass `-d chrome` or `-d macos`.
- **Missing or broken `ios/` / `android/`**: Run `./create.sh` (use `./create.sh --force` to rebuild from scratch; the script preserves `lib/main.dart`, `README.md`, `README.zh-CN.md`, and `pubspec.yaml`).
- **Run plugin unit tests only**: `cd packages/sdks/flutter && flutter test`.
