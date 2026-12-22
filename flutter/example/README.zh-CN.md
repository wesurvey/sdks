# WeSurvey Flutter example

[English](./README.md) | **简体中文**

单屏 Flutter 示例工程（含 `ios/` 与 `android/`），已通过 `wesurvey: path: ../` 依赖本仓库插件，包含 URL 输入、`fullScreen` 开关、Present、Dismiss 与事件日志。

> 仅支持 **iOS / Android**（不支持 macOS 桌面或 Chrome Web）。

## 启动

1. 安装 Flutter（≥ 3.16）以及 Xcode 或 Android Studio，确认 `flutter doctor` 对应端无 error。
2. 先启动模拟器（否则 `flutter run` 会报 `No supported devices`）：

   ```bash
   open -a Simulator                          # iOS
   flutter emulators --launch Pixel_8_API_34  # Android（推荐 API 34，勿用 Pixel 6 Pro API 32）
   flutter devices                            # 确认出现 iPhone 或 Android 设备
   ```

3. 运行：

   ```bash
   cd packages/sdks/flutter/example
   flutter pub get
   flutter run -d iPhone    # iOS
   # 或
   flutter run -d android   # Android
   ```

macOS 若 Android 端报 `Unable to locate a Java Runtime`，先设置：

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
```

## 手测步骤

1. 填入填答页 `https` 链接（形如 `https://<站点>/s2/{sid}/{hash}/`，无需手写 `wesurvey_sdk=1`）。
2. 关闭 `fullScreen` 后点 **Present**：竖屏底部约 80% 高度。
3. 半屏时旋转模拟器：横屏右侧约 50% 宽度。
4. 打开 `fullScreen` 后点 **Present**：铺满整屏。
5. 提交普通问卷：日志依次输出 `submitted`、关闭窗口、`dismissed`（抽奖/外链结束页不会自动关）。
6. 弹窗未关时再次 **Present**：日志输出 `already_presented`（`PlatformException`）。
7. 输入 `http://example.com` 点 **Present**：日志输出 `unsupported_scheme`。
8. 点 **Dismiss** 或半屏遮罩：日志输出 `dismissed`。

## 常见问题

- **`No supported devices connected`**：先启动 iOS 或 Android 模拟器并用 `flutter devices` 确认可见，不要用 `-d chrome` 或 `-d macos`。
- **缺失或重建 `ios/`、`android/`**：执行 `./create.sh`（丢掉重建用 `./create.sh --force`，脚本会保留 `lib/main.dart`、`README.md`、`README.zh-CN.md`、`pubspec.yaml`）。
- **只跑插件单测**：`cd packages/sdks/flutter && flutter test`。
