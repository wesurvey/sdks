# WeSurvey HarmonyOS Example

**English** | [简体中文](./README.zh-CN.md)

Single-screen HarmonyOS Stage example app (API 12+), depending on `@wesurvey/app-sdk` via `file:../../wesurvey`, with a URL input, `fullScreen` toggle, Present, Dismiss, and event log.

## Getting Started

1. Install [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/) and confirm **API 12+** (`5.0.0(12)`) and a Phone emulator image are installed in SDK Manager.
2. **Open** `packages/sdks/harmonyos/example` (do not open `wesurvey/`, which is the HAR library).
3. Wait for **Sync / ohpm install** in the bottom right to finish and verify `@wesurvey/app-sdk` resolves cleanly.
4. Start an API 12+ emulator (or connect a device and sign in with your Huawei account to sign), then click Run.

## Manual Test Steps

1. Enter an `https` fill page URL (e.g. `https://<host>/s2/{sid}/{hash}/`; no need to add `wesurvey_sdk=1`).
2. Turn off `fullScreen` and tap **Present**: portrait sheet covers ~80% height from the bottom.
3. Rotate the device while in half-sheet mode: landscape sheet covers ~50% width from the right.
4. Turn on `fullScreen` and tap **Present**: fills the entire screen, and the top-right close button clears the status bar safe area.
5. Submit a normal survey: log prints `submitted`, the dialog closes, and `dismissed` is logged (lottery / external-link end pages stay open).
6. Tap **Present** again while already presented: log prints `already_presented`.
7. Enter `http://example.com` and tap **Present**: log prints `unsupported_scheme`.
8. Tap **Dismiss** or the half-sheet backdrop: log prints `dismissed`.

## Troubleshooting

- **ohpm cannot find `@wesurvey/app-sdk`**: Verify `entry/oh-package.json5` points to `packages/sdks/harmonyos/wesurvey` (contains `oh-package.json5` and `Index.ets`).
- **Missing `openCustomDialog` / `ComponentContent` compile errors**: Your SDK is older than API 12; upgrade to API 12+ in DevEco Studio.
- **No Run button after opening**: Confirm you opened `harmonyos/example` instead of the `wesurvey/` HAR directory.
- **Page failed to load**: Verify emulator network access and confirm `entry/src/main/module.json5` declares `ohos.permission.INTERNET`.
- **Reset example**: Run `git checkout -- packages/sdks/harmonyos/example` to revert local breakage.
