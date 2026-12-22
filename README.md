# WeSurvey App Embed SDKs

**English** | [简体中文](./README.zh-CN.md)

Embed Tencent WeSurvey fill pages in host apps via `WeSurvey.present`. Supports half-sheet (default: bottom 80% in portrait, right 50% in landscape) and full-screen (`fullScreen`) presentation, notifying the host on submission over JSBridge.

## Platforms

| Platform | Implementation | Minimum Requirements | Docs | Example |
| --- | --- | --- | --- | --- |
| iOS | Swift Package (native) | iOS 13+, Swift 5.7 | [ios/README.md](./ios/README.md) | [ios/Examples/Host/README.md](./ios/Examples/Host/README.md) |
| Android | Kotlin library (native) | minSdk 21, compileSdk 34 | [android/README.md](./android/README.md) | [android/sample/README.md](./android/sample/README.md) |
| HarmonyOS | HAR (`CustomDialog` + `Web`) | API 12+ | [harmonyos/README.md](./harmonyos/README.md) | [harmonyos/example/README.md](./harmonyos/example/README.md) |
| Flutter | Thin native wrapper (no WebView) | Flutter 3.16+, Dart 3 | [flutter/README.md](./flutter/README.md) | [flutter/example/README.md](./flutter/example/README.md) |
| React Native | Thin native wrapper (no Expo Go) | RN 0.73+ | [react-native/README.md](./react-native/README.md) | [react-native/example/README.md](./react-native/example/README.md) |
| Web | Zero-dependency `iframe` embed (`embedSystem`) | Modern browsers | [web/README.md](./web/README.md) | [web/example/README.md](./web/example/README.md) |

> No `package.json` at this root (native SDKs stay outside pnpm). Current version: **`0.1.0`** (MIT). **Local path integration** is ready now; **centralized registry installs** (SPM / Maven Central / OHPM / pub.dev / npm) are **Coming soon**.

## Unified API

```text
WeSurvey.present(...) -> Session
Session.dismiss()
onEvent: loaded | submitted | dismissed | failed
```

| Option | Default | Description |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` or `fullScreen` |
| `portraitHeightFraction` | `0.8` | Portrait half-sheet height ratio, clamped to `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | Landscape half-sheet width ratio, clamped to `0.5..0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss after normal submission (controlled by `auto_close`) |
| `dismissOnBackdrop` | `true` | Dismiss half-sheet on backdrop tap |
| `extraAllowedHosts` | `[]` | Additional allowed hosts besides the survey URL host |

## Security & Constraints

- Loads **https** only and idempotently appends `wesurvey_sdk=1` (the fill page only sends JSBridge events when this query is `1`).
- Allows only the current survey host by default; extend via `extraAllowedHosts`.
- At most one foreground `Session` at a time; calling `present` again fails with `already_presented`.
- iOS uses a non-persistent `WKWebsiteDataStore`, disables file access, and reports SSL errors via the `failed` event.
- Android hosts the WebView in a translucent `WeSurveyActivity` so file-upload pickers (`onShowFileChooser`), video fullscreen (`onShowCustomView`), and runtime media/location permission prompts work without requiring `FragmentActivity`. Host apps that use camera, microphone, or geolocation questions still need to declare the corresponding permissions in their own `AndroidManifest.xml`.

## Related Docs

- Protocol specification: [protocol/README.md](./protocol/README.md) (with `schema.json`, `configuration.schema.json`, `errors.schema.json`, and `fixtures/`)
- Adaptation guide for engineers & AI coding agents: [ADAPTATION_GUIDE.md](./ADAPTATION_GUIDE.md)
- Setup, unit tests, launch guides, and manual test matrix: [TESTING.md](./TESTING.md)
- Product docs: `packages/docs/docs/developer/wj-zh/sdk/app.mdx`
