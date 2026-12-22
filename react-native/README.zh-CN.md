# WeSurvey React Native

[English](./README.md) | **简体中文**

`@wesurvey/react-native` 薄封装 iOS / Android 原生 SDK，不依赖 `react-native-webview`。

- **要求**：React Native ≥ 0.73；iOS 13+、Android minSdk 21（**不支持 Expo Go / Web**）
- **依赖方式**：当前请用本地 `file:` 依赖；npm 分发 **Coming soon**（发布版会自动依赖已发布的原生 `WeSurvey` / `cn.wesurvey:app-sdk` `0.1.0`）
- **相关**：[协议](../protocol/README.zh-CN.md) · [测试与场景表](../TESTING.md) · [Example 说明](example/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

宿主 `package.json`：

```json
{
  "dependencies": {
    "@wesurvey/react-native": "file:../相对路径/packages/sdks/react-native"
  }
}
```

```bash
npm install
cd ios && pod install && cd ..
```

### 方式二：npm（Coming soon）

```bash
npm install @wesurvey/react-native
cd ios && pod install && cd ..
```

> 使用 npm 安装时无需配置下方的 Metro `watchFolders`。

`react-native.config.js` 已配置 autolink（通过 RN 新架构 Interop Layer 暴露 `NativeModules.WeSurvey`）。

### 本地软链注意事项（Metro）

若通过 `file:` / 软链引入本目录，需在宿主 `metro.config.js` 将包目录加入 `watchFolders` 并指定 `nodeModulesPaths`，否则 Metro 会报 `Cannot find module '@wesurvey/react-native'`：

```js
const path = require('path');
const { getDefaultConfig, mergeConfig } = require('@react-native/metro-config');

const sdkRoot = path.resolve(__dirname, '../..'); // 指向 packages/sdks/react-native

module.exports = mergeConfig(getDefaultConfig(__dirname), {
  watchFolders: [sdkRoot],
  resolver: {
    nodeModulesPaths: [path.resolve(__dirname, 'node_modules')],
  },
});
```

修改 `metro.config.js` 后重启 Metro 时请加 `--reset-cache`。

Android 宿主 Manifest 需保留 `<uses-permission android:name="android.permission.INTERNET" />`。

## 快速使用

```tsx
import { WeSurvey, type WeSurveySession } from '@wesurvey/react-native';

try {
  const session: WeSurveySession = await WeSurvey.present({
    url: 'https://example.com/s2/{sid}/{hash}/',
    presentationMode: 'halfSheet', // 或 'fullScreen'
    onEvent: (event) => {
      // event.type: loaded | submitted | dismissed | failed
      // event.payload?: Record<string, unknown>
    },
  });
  // 需要时主动关闭：await session.dismiss();
} catch (error) {
  // Promise reject 错误码：invalid_url / unsupported_scheme / already_presented / ...
}
```

## 配置项（`WeSurvey.present` 参数）

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `url` | 必填 | 填答页 `https` 链接（自动幂等追加 `wesurvey_sdk=1`） |
| `presentationMode` | `'halfSheet'` | `'halfSheet'` / `'fullScreen'` |
| `portraitHeightFraction` | `0.8` | 竖屏半屏高度比例，夹紧到 `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | 横屏半屏宽度比例，夹紧到 `0.5..0.8` |
| `dismissOnSubmit` | `true` | 交卷后是否自动关闭 |
| `dismissOnBackdrop` | `true` | 半屏点击遮罩是否关闭 |
| `extraAllowedHosts` | `[]` | 额外允许加载的域名 |
| `onEvent` | 可选 | 事件回调 `(event) => void` |

## 权限与能力说明

包本身**不会**强行注入敏感权限。基础题型、附件上传与视频全屏开箱即用；仅当问卷用到以下能力时，才需在宿主工程补充声明：

- **Android**（`android/app/src/main/AndroidManifest.xml`）：定位题声明 `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`，H5 实时采集声明 `CAMERA` / `RECORD_AUDIO`（SDK 会在已声明时按需动态申请）。
- **iOS**（`ios/<App>/Info.plist`）：按需添加 `NSLocationWhenInUseUsageDescription`、`NSCameraUsageDescription`、`NSMicrophoneUsageDescription`、`NSPhotoLibraryUsageDescription`。

详情见 [Android README](../android/README.zh-CN.md) 与 [iOS README](../ios/README.zh-CN.md)。

## 运行 Example

```bash
cd packages/sdks/react-native/example
./create.sh
cd host
npx react-native run-ios      # 或 run-android
```

详细步骤与常见问题见 [example/README.zh-CN.md](example/README.zh-CN.md)。
