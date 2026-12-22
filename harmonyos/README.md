# WeSurvey HarmonyOS SDK

**English** | [简体中文](./README.zh-CN.md)

Open WeSurvey fill pages in your HarmonyOS app as a half-sheet (bottom 80% in portrait, right 50% in landscape) or full-screen dialog via `WeSurvey.present`. Built with API 12+ `openCustomDialog` and `Web`, with automatic status bar and navigation bar safe-area handling.

- **Requirements**: API 12+ (`5.0.0(12)`), phone / tablet
- **Package**: `@wesurvey/app-sdk`
- **Constraints**: Loads `https` only; pass the page `UIContext`; declares `ohos.permission.INTERNET` (hosts are recommended to declare it too)
- **Related**: [Protocol](../protocol/README.md) · [Testing & Matrix](../TESTING.md) · [Example](example/README.md)

## Installation

### Option 1: Local HAR (available now)

Host module `oh-package.json5` (point to `harmonyos/wesurvey`, not the `harmonyos` root):

```json5
{
  "dependencies": {
    "@wesurvey/app-sdk": "file:path/to/packages/sdks/harmonyos/wesurvey"
  }
}
```

Then run:

```bash
ohpm install
```

### Option 2: OHPM registry (Coming soon)

```bash
ohpm install @wesurvey/app-sdk
```

## Quick Start

Call from a `@Component` page:

```ets
import {
  WeSurvey,
  WeSurveyConfiguration,
  WeSurveyPresentationMode,
  WeSurveySession,
} from '@wesurvey/app-sdk';

const config = new WeSurveyConfiguration();
config.presentationMode = WeSurveyPresentationMode.HalfSheet; // or FullScreen

try {
  const session: WeSurveySession = WeSurvey.present({
    uiContext: this.getUIContext(),
    url: 'https://example.com/s2/{sid}/{hash}/',
    configuration: config,
    onEvent: (event) => {
      // event.type: loaded | submitted | dismissed | failed
      // event.payload?: { answer_hash, auto_close, reason, code, message }
    },
  });
  // Dismiss programmatically when needed: session.dismiss();
} catch (error) {
  // WeSurveyException.code: invalid_url / unsupported_scheme / already_presented / ...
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
| `extraAllowedHosts` | `[]` | Additional allowed hosts |

The SDK idempotently appends `wesurvey_sdk=1`. Calling `present` again throws `already_presented`.

## Permissions & Capabilities

By default the SDK only declares `ohos.permission.INTERNET` and does **not** inject sensitive permissions into your app. Standard questions and file/media upload (via system `PhotoViewPicker` / `DocumentViewPicker` / `cameraPicker`) work out of the box with no extra configuration.

If your surveys use the question types below, declare the corresponding permissions in your host module's `src/main/module.json5` — the SDK checks declarations at runtime and only prompts the user when declared:

| Survey feature | Permissions to declare in host `module.json5` |
| --- | --- |
| Location question (GPS) | `ohos.permission.APPROXIMATELY_LOCATION` (and optionally `ohos.permission.LOCATION` for precise location; **must** be declared together with `APPROXIMATELY_LOCATION`) |
| H5 camera capture (WebRTC) | `ohos.permission.CAMERA` |
| H5 microphone capture | `ohos.permission.MICROPHONE` |
| File / photo / video upload | None required (system picker; handles cancellation and camera-unavailable fallback automatically) |

Example (`entry/src/main/module.json5`):

```json5
"requestPermissions": [
  { "name": "ohos.permission.INTERNET" },
  {
    "name": "ohos.permission.APPROXIMATELY_LOCATION",
    "reason": "$string:location_reason",
    "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
  },
  {
    "name": "ohos.permission.LOCATION",
    "reason": "$string:location_reason",
    "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
  }
]
```

> **Emulator note**: Current HarmonyOS emulators may fail to create WebGL contexts inside ArkWeb (affecting GL-based maps) and omit the system camera app. Verify map rendering and camera capture on a real device.

## Running the Example

DevEco Studio → **Open** → select `packages/sdks/harmonyos/example` (do not open `wesurvey/`). After Sync finishes, run on an API 12+ emulator or device. See [example/README.md](example/README.md) for details.
