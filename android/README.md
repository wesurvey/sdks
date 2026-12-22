# WeSurvey Android SDK

**English** | [简体中文](./README.zh-CN.md)

Open WeSurvey fill pages in your Android app as a half-sheet (bottom 80% in portrait, right 50% in landscape) or full-screen dialog via `WeSurvey.present`.

- **Requirements**: minSdk 21, compileSdk 34 (any `Activity`; Kotlin / Java supported)
- **Constraints**: Loads `https` only; call on the main thread; `INTERNET` permission is declared by the library (merged automatically); supports file-upload picker, fullscreen video, and manifest-gated runtime permissions via an internal translucent `WeSurveyActivity` (no `FragmentActivity` required)
- **Related**: [Protocol](../protocol/README.md) · [Testing & Matrix](../TESTING.md) · [Sample](sample/README.md)

## Installation

### Option 1: Local module (available now)

Host `settings.gradle.kts`:

```kotlin
include(":wesurvey-app-sdk")
project(":wesurvey-app-sdk").projectDir =
    file("path/to/packages/sdks/android/app-sdk")
```

Host `app/build.gradle.kts`:

```kotlin
dependencies {
    implementation(project(":wesurvey-app-sdk"))
}
```

### Option 2: Maven Central (Coming soon)

```kotlin
dependencies {
    implementation("cn.wesurvey:app-sdk:0.1.0")
}
```

> Before publishing, you can also run `./gradlew :app-sdk:publishToMavenLocal` inside `packages/sdks/android` for local Maven integration testing.

## Quick Start

### Kotlin

```kotlin
import cn.wesurvey.sdk.WeSurvey
import cn.wesurvey.sdk.WeSurveyConfiguration
import cn.wesurvey.sdk.WeSurveyException
import cn.wesurvey.sdk.WeSurveyPresentationMode

val config = WeSurveyConfiguration(
    presentationMode = WeSurveyPresentationMode.HalfSheet, // or FullScreen
)

try {
    val session = WeSurvey.present(
        this, // Activity, call on main thread
        "https://example.com/s2/{sid}/{hash}/",
        config,
    ) { event ->
        when (event.type) {
            "loaded" -> Unit
            "submitted" -> Log.d("WeSurvey", "${event.answerHash} ${event.autoClose}")
            "dismissed" -> Log.d("WeSurvey", event.reason ?: "")
            "failed" -> Log.w("WeSurvey", event.errorCode ?: "")
        }
    }
    // Dismiss programmatically when needed: session.dismiss()
} catch (error: WeSurveyException) {
    Log.w("WeSurvey", error.code) // invalid_url / unsupported_scheme / already_presented / ...
}
```

### Java

```java
WeSurveyConfiguration config = new WeSurveyConfiguration(WeSurveyPresentationMode.FullScreen);
try {
    WeSurveySession session = WeSurvey.present(
        this, "https://example.com/s2/{sid}/{hash}/", config,
        event -> Log.d("WeSurvey", event.getType())
    );
} catch (WeSurveyException error) {
    Log.w("WeSurvey", error.getCode());
}
```

## Configuration (`WeSurveyConfiguration`)

| Property | Default | Description |
| --- | --- | --- |
| `presentationMode` | `HalfSheet` | `HalfSheet` / `FullScreen` |
| `portraitHeightFraction` | `0.8` | Portrait half-sheet height ratio, clamped to `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | Landscape half-sheet width ratio, clamped to `0.5..0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss after submission |
| `dismissOnBackdrop` | `true` | Dismiss half-sheet on backdrop tap |
| `extraAllowedHosts` | `emptyList()` | Additional allowed hosts |

The SDK idempotently appends `wesurvey_sdk=1`. Calling off the main thread throws `load_failed`; a finishing/destroyed `Activity` throws `missing_presenter`.

## Permissions & Capabilities

By default the SDK only declares `INTERNET` (automatically merged) and does **not** inject sensitive permissions. Standard questions, file-upload pickers, and fullscreen video playback work out of the box with no extra host configuration.

If your surveys use the capabilities below, declare the corresponding permissions in your host `AndroidManifest.xml` — the SDK checks manifest declarations at runtime and only requests them when declared:

| Survey feature | Permissions to declare in host `AndroidManifest.xml` |
| --- | --- |
| Location question (GPS) | `android.permission.ACCESS_FINE_LOCATION` and/or `android.permission.ACCESS_COARSE_LOCATION` |
| H5 camera capture (WebRTC) | `android.permission.CAMERA` |
| H5 microphone capture | `android.permission.RECORD_AUDIO` |
| File upload / video fullscreen | None required |

> **WebView note**: Video.js skin styles require Android System WebView (Chromium) **99+** (for CSS `@layer`). On older emulators with WebView 95, upgrade the emulator image or System WebView.

## Running the Sample & Tests

Open `packages/sdks/android` in Android Studio (use **gradle-wrapper.properties / Gradle 8.9**, not Gradle 9) and run **sample**.

From the command line (on macOS you can use Android Studio's bundled JBR):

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
