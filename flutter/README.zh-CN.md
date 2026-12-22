# WeSurvey Flutter 插件

[English](./README.md) | **简体中文**

薄封装 iOS / Android 原生 SDK，不额外套 WebView。

- **要求**：Flutter ≥ 3.16、Dart 3；iOS 13+、Android minSdk 21（**不支持 Web / 桌面端**）
- **依赖方式**：当前请用本地 `path` 依赖；pub.dev 分发 **Coming soon**（发布版会自动依赖已发布的原生 `WeSurvey` / `cn.wesurvey:app-sdk` `0.1.0`）
- **相关**：[协议](../protocol/README.zh-CN.md) · [测试与场景表](../TESTING.md) · [Example 说明](example/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

宿主 `pubspec.yaml`：

```yaml
dependencies:
  wesurvey:
    path: ../相对路径/packages/sdks/flutter
```

```bash
flutter pub get
```

### 方式二：pub.dev（Coming soon）

```yaml
dependencies:
  wesurvey: ^0.1.0
```

```bash
flutter pub get
```

Android 宿主 Manifest 需保留 `<uses-permission android:name="android.permission.INTERNET" />`（无需再单独 `include` 原生 `app-sdk`）。

## 快速使用

```dart
import 'package:flutter/services.dart';
import 'package:wesurvey/wesurvey.dart';

try {
  final session = await WeSurvey.present(
    url: 'https://example.com/s2/{sid}/{hash}/',
    configuration: const WeSurveyConfiguration(
      presentationMode: WeSurveyPresentationMode.halfSheet, // 或 fullScreen
    ),
    onEvent: (event) {
      // event.type: loaded | submitted | dismissed | failed
      // event.answerHash / event.autoClose / event.payload
    },
  );
  // 需要时主动关闭：await session.dismiss();
} on PlatformException catch (error) {
  // error.code: invalid_url / unsupported_scheme / already_presented / ...
}
```

## 配置项（`WeSurveyConfiguration`）

| 参数 | 默认值 | 说明 |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` / `fullScreen` |
| `portraitHeightFraction` | `0.8` | 竖屏半屏高度比例，夹紧到 `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | 横屏半屏宽度比例，夹紧到 `0.5..0.8` |
| `dismissOnSubmit` | `true` | 交卷后是否自动关闭 |
| `dismissOnBackdrop` | `true` | 半屏点击遮罩是否关闭 |
| `extraAllowedHosts` | `[]` | 额外允许加载的域名 |

仅接受 `https`，SDK 会幂等追加 `wesurvey_sdk=1`。

## 权限与能力说明

插件**不会**强行注入敏感权限。基础题型、附件上传与视频全屏开箱即用；仅当问卷用到以下能力时，才需在宿主工程补充声明：

- **Android**（`android/app/src/main/AndroidManifest.xml`）：定位题声明 `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION`，H5 实时采集声明 `CAMERA` / `RECORD_AUDIO`（SDK 会在已声明时按需动态申请）。
- **iOS**（`ios/Runner/Info.plist`）：按需添加 `NSLocationWhenInUseUsageDescription`、`NSCameraUsageDescription`、`NSMicrophoneUsageDescription`、`NSPhotoLibraryUsageDescription`。

详情见 [Android README](../android/README.zh-CN.md) 与 [iOS README](../ios/README.zh-CN.md)。

## 运行 Example 与单测

```bash
# 先启动 iOS 或 Android 模拟器，再运行 example
cd packages/sdks/flutter/example
flutter pub get
flutter run -d iPhone    # 或 -d android

# 运行插件单测
cd packages/sdks/flutter
flutter test
```

详细步骤见 [example/README.zh-CN.md](example/README.zh-CN.md)。
