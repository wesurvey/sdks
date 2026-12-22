# WeSurvey React Native Example

**English** | [简体中文](./README.zh-CN.md)

Single-screen React Native example. The UI lives in `App.tsx`; the repo does not commit the large RN template. `./create.sh` uses a pinned official CLI to generate the gitignored `host/` project and automatically wires up `@wesurvey/react-native` and `metro.config.js`.

> Do not use Expo Go; Web is not supported. Edit `App.tsx` in this directory (not `host/App.tsx`).

## Getting Started

### 1. Generate the host project (once)

Requires Node 18+. For iOS: Xcode + CocoaPods (`brew install cocoapods`). For Android: Android Studio + API 34 emulator.

```bash
cd packages/sdks/react-native/example
./create.sh
```

The script:
- Generates `host/` using pinned `@react-native-community/cli@21.1.2 init --version 0.89.1`
- Adds `"@wesurvey/react-native": "file:../.."`
- Writes `host/metro.config.js` with `watchFolders` and `nodeModulesPaths`
- Copies `App.tsx` to `host/App.tsx`
- Runs `npm install` (and `pod install` on macOS)

### 2. Run

```bash
cd packages/sdks/react-native/example/host

# iOS (optionally pass: --simulator "iPhone 17")
npx react-native run-ios

# Android (on macOS, set JAVA_HOME if you see "Unable to locate a Java Runtime")
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
npx react-native run-android
```

To regenerate `host/`: `cd packages/sdks/react-native/example && ./create.sh --force`.

## Manual Test Steps

1. Enter an `https` fill page URL (e.g. `https://<host>/s2/{sid}/{hash}/`; no need to add `wesurvey_sdk=1`).
2. Turn off `fullScreen` and tap **Present**: portrait sheet covers ~80% height from the bottom.
3. Rotate the simulator/emulator while in half-sheet mode: landscape sheet covers ~50% width from the right.
4. Turn on `fullScreen` and tap **Present**: fills the entire screen.
5. Submit a normal survey: log prints `submitted`, the sheet closes, and `dismissed` is logged (lottery / external-link end pages stay open).
6. Tap **Present** again while already presented: Promise rejects with `already_presented`.
7. Enter `http://example.com` and tap **Present**: `unsupported_scheme`.
8. Tap **Dismiss** or the half-sheet backdrop: `dismissed`.

## Troubleshooting

- **`Error: Cannot find module '@wesurvey/react-native'`**: Confirm `host/metro.config.js` configures `watchFolders` and `nodeModulesPaths`. If Metro was started before updating the config, stop it with `Ctrl+C`, run `npx react-native start --reset-cache`, then press `r` in the simulator to reload.
- **Android `Unable to locate a Java Runtime`**: Set `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"` (you can add it to `~/.zshrc`).
- **iOS `pod install` or build cannot find `WeSurveySession`**: Confirm `packages/sdks/react-native/ios/SDK/*.swift` are file symlinks pointing to `../../../ios/Sources/WeSurvey/*.swift`, and that the dependency points to `packages/sdks/react-native` inside the repo.
- **Android build reports `Unresolved reference 'sdk'`**: Do not bypass the `projectDir.canonicalFile` symlink resolution in `packages/sdks/react-native/android/build.gradle`.
- **Android CMake reports `WeSurveySpec.h` not found**: If you changed `package.json` or dependencies, delete `host/android/build/generated/autolinking`, `host/android/app/build/generated/autolinking`, and `host/android/app/.cxx`, then rebuild.
