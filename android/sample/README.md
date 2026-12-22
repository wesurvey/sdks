# WeSurvey Android Sample (`:sample`)

**English** | [简体中文](./README.zh-CN.md)

Single-screen Android sample app (in the same `packages/sdks/android` Gradle project as `:app-sdk`) with a URL input, `fullScreen` toggle, Present, Dismiss, and event log.

## Getting Started

### Android Studio

1. Install [Android Studio](https://developer.android.com/studio) and install **Android SDK 34** plus a system image in SDK Manager.
2. **Open** `packages/sdks/android` (the directory containing `settings.gradle.kts`, not `sample/` alone).
3. **Settings → Build, Execution, Deployment → Build Tools → Gradle**: set **Use Gradle from** to **gradle-wrapper.properties file** (Gradle 8.9; do not use bundled Gradle 9).
4. Click **Sync Project with Gradle Files** and wait for it to finish.
5. Start an **API 34** emulator in Device Manager (avoid Pixel 6 Pro API 32, which often renders a black screen on macOS), wait for the home screen, select **sample**, and run.

### Command Line

On macOS without `JAVA_HOME` configured (`Unable to locate a Java Runtime`), point it to Android Studio's bundled JBR:

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
cd packages/sdks/android

# Install and launch the sample
./gradlew :sample:installDebug
adb shell am start -n cn.wesurvey.sdk.sample/.MainActivity

# Run SDK unit tests
./gradlew :app-sdk:test
```

## Manual Test Steps

1. Enter an `https` fill page URL (e.g. `https://<host>/s2/{sid}/{hash}/`; no need to add `wesurvey_sdk=1`).
2. Turn off `fullScreen` and tap **Present**: portrait sheet covers ~80% height from the bottom.
3. Rotate the emulator while in half-sheet mode: landscape sheet covers ~50% width from the right.
4. Turn on `fullScreen` and tap **Present**: fills the entire screen.
5. Submit a normal survey: log prints `submitted`, the dialog closes, and `dismissed` is logged (lottery / external-link end pages stay open).
6. Tap **Present** again while already presented: log prints `already_presented`.
7. Enter `http://example.com` and tap **Present**: log prints `unsupported_scheme`.
8. Tap **Dismiss** or the half-sheet backdrop: log prints `dismissed`.

## Troubleshooting

| Issue | Resolution |
| --- | --- |
| Run button disabled (Sync prompt) | Wait for or re-run Sync Project with Gradle Files |
| Run button disabled (No target device / offline) | Start an API 34 emulator and wait for the home screen |
| Run configuration switched to Current File | Switch the dropdown back to **sample** |
| `Unable to locate a Java Runtime` | Set `JAVA_HOME` to Android Studio's JBR (see command above) |
| Emulator screen is completely black (no status bar) | Press power button / Cold Boot / switch to API 34 / set Graphics to SwiftShader; check Logcat to confirm no `AndroidRuntime` FATAL |

- **Reset sample**: `:sample` and `:app-sdk` share pinned Gradle 8.9 / AGP 8.7.3 — do not recreate with New Project. Run `cd packages/sdks/android && ./gradlew clean && git checkout -- sample` to revert local breakage.
