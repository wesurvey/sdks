# WeSurvey App Embed Adaptation Guide

**English** | [简体中文](./ADAPTATION_GUIDE.zh-CN.md)

This guide defines how to adapt WeSurvey App embedding for additional frameworks, UI toolkits, or custom containers—designed to be followed directly by engineers **and** AI coding agents.

> **Single source of truth**: This document intentionally avoids duplicating field tables, schemas, or event payloads. Always read the canonical contract under [`protocol/`](./protocol/).

## 1. Support Tiers

| Tier | Platforms / Frameworks | Ownership |
| --- | --- | --- |
| **Tier 1 (Native Core)** | iOS (`UIKit`), Android (`Kotlin`), HarmonyOS (`ArkTS`) | Official; owns security checks, JSBridge, WebView container, and OS capabilities |
| **Tier 2 (Thin Wrappers)** | Flutter, React Native (and optional SwiftUI / Compose sugar or Expo Config Plugin when needed) | Official; thin bridge forwarding to Tier 1 only |
| **Tier 3 (Long-tail / Custom)** | uni-app / uni-app x, Capacitor / Cordova, KMP, .NET MAUI, Tauri Mobile, desktop/embedded WebViews, proprietary hybrid containers | Community / consumer team, built using this guide + `protocol/` |

## 2. Decision Tree: Choose Path A or Path B

Before writing any code, pick the path that matches your target runtime:

### Path A — Thin Wrapper Over Official Native Core (Recommended)

Use this path whenever the target framework can invoke native iOS, Android, or HarmonyOS code (for example: uni-app native/UTS plugin, Capacitor, Cordova, .NET MAUI, KMP, Flutter/RN on HarmonyOS, SwiftUI, Jetpack Compose).

- **Architecture**: Forward `present`, `dismiss`, `isPresented`, configuration, and events directly to the official Tier 1 SDK.
- **Hard rule**: **MUST NOT** instantiate another WebView or re-implement URL validation, allowlists, fraction clamping, or JSBridge parsing in the wrapper layer.
- **Reference implementations**:
  - `packages/sdks/flutter/` (MethodChannel + EventChannel thin wrapper)
  - `packages/sdks/react-native/` (NativeModules + NativeEventEmitter thin wrapper)

### Path B — Protocol-Compliant Container From Scratch (Fallback)

Use this path only when no Tier 1 native core exists on the target OS/runtime (for example: desktop WebView, embedded Linux container, or a fully custom browser host).

- **Architecture**: Implement the minimal `present` / `dismiss` / `isPresented` / `onEvent` surface backed by the platform WebView, reading the contract strictly from `protocol/`.
- **Keep Container decoupled from Presenter** when practical, so future inline embedding can reuse the WebView + bridge logic without duplicating it.
- **Reference implementations**:
  - `packages/sdks/ios/Sources/WeSurvey/`
  - `packages/sdks/android/app-sdk/src/main/java/cn/wesurvey/sdk/`
  - `packages/sdks/harmonyos/wesurvey/src/main/ets/wesurvey/`
- **Fill-page consumer**: `apps/wesurvey-web/src/components/survey-app-sdk/`

## 3. Canonical Contract Pointers

Always read these files instead of guessing defaults or field names:

| Concern | Canonical File |
| --- | --- |
| Protocol overview, JSBridge channels, capability declaration | [`protocol/README.md`](./protocol/README.md) |
| Event JSON Schema | [`protocol/schema.json`](./protocol/schema.json) |
| Configuration JSON Schema (types, defaults, clamp ranges) | [`protocol/configuration.schema.json`](./protocol/configuration.schema.json) |
| Error codes & sync vs event delivery | [`protocol/errors.schema.json`](./protocol/errors.schema.json) |
| Golden event payloads | `protocol/fixtures/events/{loaded,submitted,dismissed,failed}.json` |
| Shared conformance vectors | `protocol/fixtures/{url,allowlist,clamp}-cases.json` |
| Interactive JSBridge test page | [`protocol/fixtures/bridge.html`](./protocol/fixtures/bridge.html) |

## 4. Non-Negotiable Invariants

### Security & Compatibility (`MUST`)

- **MUST** allow only `https` survey URLs (reject `http`, `file`, `javascript`, empty strings, etc.) and idempotently append `wesurvey_sdk=1`.
- **MUST** restrict navigation by default to the current survey `url.host` plus `extraAllowedHosts` (case-insensitive exact host match; subdomains are not implicitly allowed; `about:` and `blob:` allowed).
- **MUST** enforce a single foreground `Session` at a time; a second `present` call **MUST** fail synchronously with `already_presented` without replacing the active sheet.
- **MUST** use `snake_case` error codes from `protocol/errors.schema.json`.
- **MUST** ignore unknown configuration fields and unknown event `type` / capability strings for forward compatibility.
- **MUST** cancel SSL errors and emit a `failed` event (`load_failed`); never ignore or bypass TLS certificate errors.
- **MUST** append `WeSurveySDK/<version>` to the WebView User-Agent (version only; optional runtime capabilities use `window.__WESURVEY_SDK__` as specified in `protocol/README.md`).
- **MUST** support both `halfSheet` (portrait bottom / landscape right) and `fullScreen`.
- **MUST** release the session on `dismiss`, render-process termination, or fatal load errors so subsequent `present` calls do not get stuck on `already_presented`.

### Prohibitions (`MUST NOT`)

- **MUST NOT** hardcode `wj.qq.com` (or any production survey domain) inside the SDK.
- **MUST NOT** enable `allowFileAccess` / `allowContentAccess` on WebView.
- **MUST NOT** add a second WebView layer in a Path A thin wrapper.
- **MUST NOT** initialize WebViews or send network requests before `present` is called (privacy compliance / lazy init).
- **MUST NOT** bake business-specific UI or policies (frequency capping, leave-confirmation dialogs, marketing popups, analytics reporting, heavy theme systems) into the SDK. Expose events/callbacks to the host instead.

## 5. Known Platform Pitfalls

Check these before finalizing an adaptation:

- **iOS / CocoaPods**: CocoaPods will not compile sources outside the podspec directory. Depend on the published pod/SPM package, or—inside this monorepo—use per-file symlinks (not directory symlinks or `../` globs). Provide `PrivacyInfo.xcprivacy` when shipping to the App Store.
- **Android container & file uploads**: A plain `Dialog` cannot receive host `ActivityResult` callbacks, so `<input type="file">`, camera capture, and permission prompts do not work inside `Dialog`. If the target app needs attachment/media/geolocation questions, host the WebView in a Fragment or lightweight Activity with `WebChromeClient` (and handle Edge-to-Edge insets + IME).
- **Android Proguard / R8**: Keep the JSBridge class and its `@JavascriptInterface` methods (`packages/sdks/android/app-sdk/consumer-rules.pro`).
- **React Native (modern versions)**: Read `reactContext.currentActivity` (newer RN removes `ReactContextBaseJavaModule.currentActivity`); on monorepo symlinks, resolve Gradle paths through `projectDir.canonicalFile`.
- **HarmonyOS**: Render via a full-screen `CustomDialog` / `ComponentContent` + `Web` (do not rely on an empty `bindSheet`). Pass `uiContext` explicitly, load the target URL directly as `Web({ src })`, and account for `avoidAreaChange` (system bars, cutout, navigation indicator, keyboard).
- **WebView session & cookies**: Keep storage/cookie behavior intentional and documented; do not silently leak host credentials into unrelated survey pages.
- **Documentation & release constraints**: Do not put a `package.json` in `packages/sdks/` root (native SDKs stay outside pnpm).

## 6. Verification Checklist

An adaptation is complete only when all applicable checks pass:

1. **Conformance unit tests**
   - Path A: mock the native bridge and assert `url`, `presentationMode`, fractions, `dismissOnSubmit`, `dismissOnBackdrop`, and `extraAllowedHosts` are forwarded verbatim with `snake_case` error codes preserved.
   - Path B: run automated tests against **every** case in:
     - `protocol/fixtures/url-cases.json`
     - `protocol/fixtures/allowlist-cases.json`
     - `protocol/fixtures/clamp-cases.json`
     - `protocol/fixtures/events/{loaded,submitted,dismissed,failed}.json`
2. **JSBridge contract test**
   - Host `protocol/fixtures/bridge.html` over trusted `https` (never `file://` or self-signed).
   - Verify clicking the buttons emits `loaded`, `submitted` (`auto_close: true`), `dismissed`, and `failed`.
3. **Host manual scenarios**
   - Run at minimum the core subset from [`TESTING.md`](./TESTING.md) section 7: **1, 3, 4, 6, 8, 9** (plus **5** if lottery/external end pages are used, and **2, 7, 11, 12** when modifying layout or protocol handling).

## 7. Copyable Prompt for AI Coding Agents

Replace the bracketed placeholders and paste this into your AI coding agent:

```text
Implement a WeSurvey App embed adaptation for <TARGET FRAMEWORK / PLATFORM>.

Follow these files strictly:
1. Rules & path selection: packages/sdks/ADAPTATION_GUIDE.md
   - Use Path A (thin wrapper over official native SDK) if the runtime can call iOS/Android/HarmonyOS native code.
   - Use Path B (protocol-compliant container from scratch) only if no Tier 1 native core is available.
2. Canonical protocol: packages/sdks/protocol/
   - README.md, schema.json, configuration.schema.json, errors.schema.json, fixtures/
3. Reference implementation:
   - Path A: packages/sdks/flutter/ or packages/sdks/react-native/
   - Path B: packages/sdks/ios/Sources/WeSurvey/ or packages/sdks/android/app-sdk/ or packages/sdks/harmonyos/wesurvey/
4. Verification:
   - Pass all applicable unit tests against protocol/fixtures/*.json.
   - Document how to test protocol/fixtures/bridge.html over HTTPS and report results for TESTING.md section 7 core scenarios (1, 3, 4, 6, 8, 9).

Do not add business UI, hardcoded domains, or a redundant WebView layer in a Path A wrapper.
```
