# WeSurvey React Native

**English** | [简体中文](./README.zh-CN.md)

`@wesurvey/react-native` is a thin wrapper around the native iOS and Android SDKs — no `react-native-webview` dependency.

- **Requirements**: React Native ≥ 0.73; iOS 13+, Android minSdk 21 (**no Expo Go / Web support**)
- **Distribution**: Use a local `file:` dependency for now; npm distribution is **Coming soon** (published versions depend on the published native `WeSurvey` / `cn.wesurvey:app-sdk` `0.1.0` artifacts)
- **Related**: [Protocol](../protocol/README.md) · [Testing & Matrix](../TESTING.md) · [Example](example/README.md)

## Installation

### Option 1: Local `file:` dependency (available now)

Host `package.json`:

```json
{
  "dependencies": {
    "@wesurvey/react-native": "file:../path/to/packages/sdks/react-native"
  }
}
```

```bash
npm install
cd ios && pod install && cd ..
```

### Option 2: npm (Coming soon)

```bash
npm install @wesurvey/react-native
cd ios && pod install && cd ..
```

> When installing from npm, the Metro `watchFolders` configuration below is not needed.

`react-native.config.js` configures autolinking (exposes `NativeModules.WeSurvey` via the New Architecture Interop Layer).

### Local Symlink Note (Metro)

When referencing this directory via `file:` / symlink, add the package directory to `watchFolders` and specify `nodeModulesPaths` in your host `metro.config.js`; otherwise Metro throws `Cannot find module '@wesurvey/react-native'`:

```js
const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

const sdkRoot = path.resolve(__dirname, '../..'); // points to packages/sdks/react-native

module.exports = mergeConfig(getDefaultConfig(__dirname), {
  watchFolders: [sdkRoot],
  resolver: {
    nodeModulesPaths: [path.resolve(__dirname, 'node_modules')],
  },
});
```

After updating `metro.config.js`, restart Metro with `--reset-cache`.

Keep `<uses-permission android:name="android.permission.INTERNET" />` in your Android host manifest.

## Quick Start

```tsx
import { WeSurvey, type WeSurveySession } from '@wesurvey/react-native';

try {
  const session: WeSurveySession = await WeSurvey.present({
    url: 'https://example.com/s2/{sid}/{hash}/',
    presentationMode: 'halfSheet', // or 'fullScreen'
    onEvent: (event) => {
      // event.type: loaded | submitted | dismissed | failed
      // event.payload?: Record<string, unknown>
    },
  });
  // Dismiss programmatically when needed: await session.dismiss();
} catch (error) {
  // Promise rejection codes: invalid_url / unsupported_scheme / already_presented / ...
}
```

## Configuration (`WeSurvey.present` options)

| Parameter | Default | Description |
| --- | --- | --- |
| `url` | required | Fill page `https` URL (idempotently appends `wesurvey_sdk=1`) |
| `presentationMode` | `'halfSheet'` | `'halfSheet'` / `'fullScreen'` |
| `portraitHeightFraction` | `0.8` | Portrait half-sheet height ratio, clamped to `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | Landscape half-sheet width ratio, clamped to `0.5..0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss after submission |
| `dismissOnBackdrop` | `true` | Dismiss half-sheet on backdrop tap |
| `extraAllowedHosts` | `[]` | Additional allowed hosts |
| `onEvent` | optional | Event callback `(event) => void` |

## Permissions & Capabilities

The package does **not** inject sensitive permissions. Standard questions, file uploads, and video fullscreen work out of the box. Only add the entries below if your surveys use those features:

- **Android** (`android/app/src/main/AndroidManifest.xml`): `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` (location question), `CAMERA` (H5 WebRTC capture), `RECORD_AUDIO` (H5 audio capture). The SDK automatically requests them at runtime when declared.
- **iOS** (`ios/<App>/Info.plist`): `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSPhotoLibraryUsageDescription`.

See the [Android README](../android/README.md) and [iOS README](../ios/README.md) for details.

## Running the Example

```bash
cd packages/sdks/react-native/example
./create.sh
cd host
npx react-native run-ios      # or run-android
```

See [example/README.md](example/README.md) for detailed steps and troubleshooting.
