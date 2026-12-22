# WeSurvey App SDK 测试文档

在 **macOS** 上从零装环境、跑自动化单测、启动各端宿主并手测。产品名 **WeSurvey**。协议见 [protocol/README.md](./protocol/README.md)。各端 API 用法见对应 README；**本文件写安装、测试场景表与怎么把测试项目跑起来**。

宿主目录跟各端生态，不要改成同一个词：

| 端 | 目录 | README |
| --- | --- | --- |
| iOS | `Examples/Host/` | [ios/README.md](./ios/README.md) |
| Android | `sample/`（`:sample`） | [android/README.md](./android/README.md) |
| HarmonyOS | `example/` | [harmonyos/README.md](./harmonyos/README.md) |
| Flutter | `example/` | [flutter/README.md](./flutter/README.md) |
| React Native | `example/` | [react-native/README.md](./react-native/README.md) |
| 填答页 H5 | JSBridge | `apps/wesurvey-web/src/components/survey-app-sdk/` |

目录：

1. [测什么](#1-测什么三层)
2. [共用前提](#2-共用前提)
3. [环境安装](#3-环境安装macos)
4. [第一层：自动化单测](#4-第一层自动化单测)
5. [第二层：JSBridge 契约](#5-第二层jsbridge-契约)
6. [第三层：启动测试项目](#6-第三层启动测试项目)
7. [手测场景](#7-手测场景五端同一张表)
8. [端差异](#8-端差异手测时不要误判)
9. [检查清单](#9-检查清单)
10. [相关路径](#10-相关路径)

---

## 1. 测什么（三层）

| 层 | 测什么 | 要不要模拟器 | CI |
| --- | --- | --- | --- |
| 1 单测 | 比例夹紧、`wesurvey_sdk=1` 幂等、https 校验、allowlist、golden JSON、H5 组包、Flutter/RN 把参数转给原生 | 否（iOS XCTest 需要指定 Simulator destination，但不点 UI） | 应跑 |
| 2 契约 | `protocol/fixtures/bridge.html` 经 https 被 present，打出 `loaded` / `submitted` / `dismissed` / `failed` | 要 | 无模拟器可跳过 |
| 3 宿主 | 各端同一套单屏：URL、fullScreen、Present、Dismiss、日志 | 要 | 手测 |

这些宿主 **不是**可上架产品 App，只是单屏测试页。删掉某端 example 不影响该端 SDK 库。iOS `Examples/Host/WeSurveyExample.xcodeproj`、Android `:sample`、HarmonyOS `example/`、Flutter `example/`（含 `ios/` `android/`）都是完整可 Run 的工程；本地编坏了用 git 还原该目录，不要 New Project。RN 不提交官方模板，`example/create.sh` 生成 `host/`；丢掉重来：`./create.sh --force`。Flutter 平台目录丢掉重建：`example/create.sh --force`。

**不测**

- 发 CocoaPods / Maven / ohpm / npm / pub.dev
- Flutter Web、RN Expo Go、RN Web
- 网站 JS overlay

按要测的端装工具，不必五端一次装齐：

| 要测 | 先装 |
| --- | --- |
| H5 单测 | Node + `pnpm install`（仓库根） |
| iOS | Xcode + 模拟器 |
| Android | Android Studio + API 34 模拟器 |
| Flutter | 上面 iOS 或 Android + Flutter SDK |
| React Native | Node + Xcode 或 Android Studio |
| HarmonyOS | DevEco Studio + API 12+ SDK / 模拟器或真机 |

---

## 2. 共用前提

### 2.1 填答 URL

- 投放页复制，形如 `https://<站点>/s2/{sid}/{hash}/`
- **必须 https**。`http://`、`file://`、空字符串只用来测错误码
- 不要手写 `wesurvey_sdk=1`，`present` 会幂等补上
- 自签证书通常变成 `failed` / `load_failed`，不要当「非法 URL」用例
- `protocol/fixtures/bridge.html` 只能验证 JSBridge：先放到**可信 https** 再 present 该 URL，禁止 `file://`

建议准备：

| 问卷 | 用途 |
| --- | --- |
| 普通问卷，交卷后结束页无抽奖、无外跳 | 交卷自动关 |
| 抽奖或外链结束页 | `auto_close: false` |
| 任意已发布问卷 | 半屏 / 全屏 / 旋转 / Dismiss |

### 2.2 期望事件

信封：`{ source: "wesurvey", version: 1, type, payload }`。日志里至少能看到 `type`。

| type | payload | 何时 |
| --- | --- | --- |
| `loaded` | 可空 | 填答页就绪 |
| `submitted` | `answer_hash`；`auto_close` 缺省视为 true | 交卷成功 |
| `dismissed` | `reason`: `user` \| `submitted` \| `host` \| `error` | 窗关掉之后 |
| `failed` | `code` / `message` | 加载失败（同步校验失败是抛错/打日志，不走这个） |

同步错误码（present 失败、不弹窗）：

`invalid_url` | `unsupported_scheme` | `host_not_allowed` | `already_presented` | `missing_presenter` | `load_failed`

Flutter 是 `PlatformException.code`；RN 是 Promise reject 的 snake_case。

### 2.3 各端宿主界面（应一致）

白底/系统底单屏：URL 输入、`fullScreen` 开关、**Present**、**Dismiss**、事件日志。没有比例滑杆——「改比例」用第 4 节单测，或临时改宿主源码里的 `portraitHeightFraction` / `landscapeWidthFraction`。

---

## 3. 环境安装（macOS）

本节按「从零」写。已经装过的跳到对应「验证」命令即可。

### 3.0 共用：Homebrew、仓库、H5

1. 安装 [Homebrew](https://brew.sh)（没有的话）：

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

   Apple Silicon 装完按提示把 `brew` 加进 `~/.zprofile`。

2. 本仓库已 clone。H5 / 投放页单测需要 Node 与 pnpm（仓库用 pnpm）：

   ```bash
   node -v          # 建议 18+
   pnpm -v
   cd <仓库根>
   pnpm install     # 只为 H5；原生 SDK 不进 pnpm
   ```

   没有 pnpm：`corepack enable && corepack prepare pnpm@latest --activate`，或 `brew install pnpm`。

---

### 3.1 Xcode（iOS / Flutter iOS / RN iOS）

1. App Store 搜 **Xcode** 安装，或从 [Apple Developer](https://developer.apple.com/xcode/) 下。体积大，装完打开一次，点同意许可。
2. 装 Command Line Tools，并切到完整 Xcode（不要停在只有 CLT）：

   ```bash
   xcode-select --install
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -license accept
   ```

3. Xcode → **Settings → Platforms**（或 Components）：装一个 **iOS Simulator** runtime。
4. **Xcode → Open Developer Tool → Simulator**，或：

   ```bash
   xcrun simctl list devices available
   open -a Simulator
   ```

5. 测 Flutter / RN 的 iOS 时再装 CocoaPods：

   ```bash
   brew install cocoapods
   pod --version
   ```

验证：

```bash
xcodebuild -version
xcrun simctl list devices available
```

最低：iOS 13。手测用最新 iPhone 模拟器即可。

---

### 3.2 Android Studio（Android / Flutter Android / RN Android）

1. 打开 [Android Studio](https://developer.android.com/studio)，下 macOS 版（Apple Silicon 选 ARM）。拖进 `/Applications`。
2. 第一次启动走 Setup Wizard，选 **Standard**，等 SDK 下完。
3. **Settings → Languages & Frameworks → Android SDK**：
   - **SDK Platforms**：勾 **Android 14.0（API 34）**，Apply。
   - **SDK Tools**：勾 Android SDK Build-Tools、Android SDK Platform-Tools、Android Emulator。
4. **Device Manager**（工具栏手机图标）→ **Create Device**：
   - 手机皮肤任选（Pixel 8 / Medium Phone 均可）。
   - 系统镜像选 **API 34**（推荐 Google APIs，ARM 64）。
   - **不要**用 Pixel 6 Pro **API 32**：macOS 上经常整屏假黑、连状态栏都没有。
5. 点 ▶ 启动 AVD，等到能看到系统桌面（不是纯黑）。
6. 本仓库 Android 工程必须用 **Gradle Wrapper 8.9**，禁止 Studio 自带 Gradle 9：

   **Settings → Build, Execution, Deployment → Build Tools → Gradle**  
   **Use Gradle from** 选 **gradle-wrapper.properties file**。

命令行（zsh）建议写进 `~/.zshrc`：

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$PATH:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator"
```

验证：

```bash
adb version
adb devices          # 模拟器开机后应有一行 `device`，不是 `offline`
```

---

### 3.3 Flutter

Flutter 插件会编旁边的 `packages/sdks/ios` 与 `android`，**不要**把 `packages/sdks/flutter` 单独拷走。不支持 Flutter Web。

先完成 [3.1](#31-xcodeios--flutter-ios--rn-ios) 或 [3.2](#32-android-studioandroid--flutter-android--rn-android)（测哪端装哪端）。

1. 安装 Flutter SDK（≥ 3.16，稳定版即可）。任选一种：

   ```bash
   brew install --cask flutter
   ```

   或官方 zip：[Install Flutter on macOS](https://docs.flutter.dev/get-started/install/macos)，解压后：

   ```bash
   export PATH="$PATH:$HOME/develop/flutter/bin"   # 改成你的解压路径
   ```

2. 接受 Android 许可（装了 Android Studio 时）：

   ```bash
   flutter doctor --android-licenses
   ```

3. 检查：

   ```bash
   flutter doctor
   ```

   期望：

   - Flutter / Dart：无 error
   - Xcode：测 iOS 时必须绿；CocoaPods 已装
   - Android toolchain：测 Android 时必须绿
   - 有一台模拟器或真机（`flutter devices` 能列出来）

   `doctor` 里 Chrome / VS Code / IntelliJ 缺了不影响本 SDK 手测。

4. 第一次跑 iOS 若提示签名：用模拟器即可，不必真机证书。

验证：

```bash
flutter --version
flutter devices
```

---

### 3.4 DevEco Studio（HarmonyOS）

仓库里 `harmonyos/example/` 是完整 Stage 应用。装好 DevEco 后 **Open** 该目录即可 Run，不用新建工程。

1. 打开 [DevEco Studio 下载页](https://developer.huawei.com/consumer/cn/deveco-studio/)，下 **macOS** 安装包（需华为账号登录）。
2. 安装 `.dmg`，第一次启动：
   - 同意协议。
   - **Configure SDK**：选 HarmonyOS / HarmonyOS NEXT，至少 **API 12**（或文档写的更高 NEXT API）。
   - 等 SDK、模拟器镜像下完。路径不要指到 `packages/sdks/harmonyos` 根，SDK 装在 DevEco 自己的 sdk 目录。
3. **Tools → SDK Manager** 确认已装：
   - HarmonyOS SDK（API 12+）
   - Emulator / 系统镜像（phone）
4. ohpm 随 DevEco 命令行工具提供。把 DevEco 的 `tools` / `command-line-tools` 加进 `PATH`（具体子目录随版本，在 DevEco → Settings → SDK 能看到）。新开终端：

   ```bash
   ohpm -v
   hdc version        # 有的版本叫 hdc，用来列真机
   ```

   若找不到命令：DevEco → **Terminal** 里跑（它已配 PATH），或从 SDK 页复制 command-line-tools 路径。

5. 设备二选一：
   - **模拟器**：Device Manager → 建 Phone，API 12+，Start，等到桌面。
   - **真机**：开发者选项 + 调试；USB 连上后 DevEco 能识别。phone / tablet 均可。

验证：DevEco 能 **Open** `packages/sdks/harmonyos/example`，且设备下拉框里有在线设备。

SDK 源码在 **`packages/sdks/harmonyos/wesurvey`**（含 `oh-package.json5` 与 `Index.ets`）。example 已经 `file:` 指到这一层，不要指到 `harmonyos/` 根目录。

---

### 3.5 Node 与 React Native CLI

测 RN 或只跑 RN 单测时需要。**不要用 Expo Go**。

1. Node **18+**（建议 LTS）。已有可跳过。没有：

   ```bash
   brew install node
   # 或 nvm: https://github.com/nvm-sh/nvm
   node -v
   npm -v
   ```

2. Watchman 可选，文件监听更稳：

   ```bash
   brew install watchman
   ```

3. iOS 还要 Xcode + CocoaPods；Android 还要 Android Studio（[3.1](#31-xcodeios--flutter-ios--rn-ios) / [3.2](#32-android-studioandroid--flutter-android--rn-android)）。

4. 验证 CLI：

   ```bash
   npx @react-native-community/cli --version
   ```

   file 依赖必须落到本仓库 `packages/sdks/react-native`，否则 iOS podspec 找不到 `../../ios/Sources/WeSurvey`。

---

## 4. 第一层：自动化单测

不启问卷 UI。改协议（`protocol/README.md` / `protocol/schema.json` / `protocol/fixtures/`）后，H5 与各原生解析必须一起绿。

### 4.1 填答页 H5 + 投放页片段

在 `apps/wesurvey-web`（本机必须 `--runInBand`，禁止全量 `pnpm test`）：

```bash
cd apps/wesurvey-web
node build/cli.js test src/components/survey-app-sdk --runInBand
node build/cli.js test src/routes/deliver/embedded/-components/__tests__/app-embed-snippets.test.ts --runInBand
```

覆盖：golden 事件组包/解析、仅 `wesurvey_sdk=1` 才 notify、投放页五端 `WeSurvey.present` 片段。

### 4.2 iOS

```bash
cd packages/sdks/ios
xcodebuild test -scheme WeSurvey -destination 'platform=iOS Simulator,name=iPhone 17'
```

模拟器名字以 `xcrun simctl list devices available` 为准。覆盖：比例夹紧、query 幂等、http 拒绝、allowlist、golden 事件。

### 4.3 Android

```bash
cd packages/sdks/android
./gradlew :app-sdk:test
```

Studio 里对 `app-sdk` 跑 `WeSurveyCoreTest`。覆盖同 iOS 核心逻辑。

### 4.4 Flutter

```bash
cd packages/sdks/flutter
flutter test
```

MethodChannel mock：`present` 把 url / `fullScreen` / `dismissOnBackdrop` 交给原生。

### 4.5 React Native

测试在 `packages/sdks/react-native/src/__tests__/index.test.ts`。包本身未带 Jest script，需要能 mock `react-native` 的 Jest 环境（例如已 `pnpm install` 的前端工程，或宿主 RN 工程）。覆盖：把 `url`、`fullScreen`、`extraAllowedHosts` 交给 `NativeModules.WeSurvey`。

### 4.6 HarmonyOS

当前没有独立单元测试工程。第 6、7 节手测覆盖行为。

---

## 5. 第二层：JSBridge 契约

1. 把 `packages/sdks/protocol/fixtures/bridge.html` 放到可信 **https** 站点（不要 `file://`，不要自签）。
2. 任意一端宿主 present 该 URL。
3. 页内会依次尝试 `webkit.messageHandlers.WeSurvey`、`window.WeSurvey.postMessage`、`parent.postMessage`。
4. 宿主日志应出现 `loaded`，点页内按钮应出现 `submitted`（`auto_close: true`）、`dismissed`、`failed`。

Golden JSON：`protocol/fixtures/events/{loaded,submitted,dismissed,failed}.json`。

---

## 6. 第三层：启动测试项目

启动成功的标志：单屏上有 URL 输入、`fullScreen`、Present、Dismiss、日志。然后做第 7 节同一张表。

### 6.1 Android sample

工程：`packages/sdks/android`（有 `settings.gradle.kts` 的那一层）。模块 `:sample`，applicationId `cn.wesurvey.sdk.sample`。

**Android Studio**

1. **Open** → 选 `packages/sdks/android`。不要只开 `app-sdk` 或 `sample`。
2. 确认 Gradle 来自 **gradle-wrapper.properties**（8.9），点大象 **Sync Project with Gradle Files**，等结束。
3. Device Manager 把 **API 34** 模拟器 Start，等到系统桌面。`adb devices` 为 `device`。
4. 顶部 configuration 选 **sample**（不要 Current File）。播放键变绿再 Run。
5. 应看到白底「WeSurvey Sample」。

**命令行**（模拟器已开机）：

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
cd packages/sdks/android
./gradlew :sample:installDebug
adb shell am start -n cn.wesurvey.sdk.sample/.MainActivity
```

**Run 灰色**：悬停播放键看 tooltip。

| tooltip / 现象 | 处理 |
| --- | --- |
| Gradle project sync is needed | 等 Sync；失败再点 Sync |
| No target device / offline / waiting | Device Manager 把 AVD Start，不要停在「有名字但已死」 |
| Current File | 下拉框改回 **sample** |

**整机黑屏**（没有状态栏）：电源键解锁 → Cold Boot → 换 API 34 → 模拟器 Graphics **SwiftShader**。`BUILD SUCCESSFUL` 只说明 APK 装上了。Logcat 过滤 `cn.wesurvey.sdk.sample` / `AndroidRuntime`，没有 FATAL 不要当 crash。

---

### 6.2 iOS Example

工程：`packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj`。已经用本地 SPM 链上 `packages/sdks/ios` 的 `WeSurvey`。不用新建 App，不用 Add Local。

1. `open packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj`
2. 顶部设备选 **iPhone 模拟器**（如 iPhone 17，以 `xcrun simctl list devices available` 为准）。⌘R。
3. 应看到导航栏「WeSurvey Example」、URL、`fullScreen`、Present、Dismiss、日志。

命令行：

```bash
cd packages/sdks/ios/Examples/Host
xcodebuild -scheme WeSurveyExample -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Package 解析失败：确认 `packages/sdks/ios/Package.swift` 存在。若 Xcode 提示 `Missing package product 'WeSurvey'`，检查是否同时打开了另一个也引用 `packages/sdks/ios` 的 Xcode 窗口；关闭另一个窗口后执行 **File → Packages → Reset Package Caches**（或重启 Xcode）。这是 UIKit 工程。

---

### 6.3 HarmonyOS example

工程：`packages/sdks/harmonyos/example`。完整 Stage 应用，entry 已依赖 `file:../../wesurvey`，并声明 `ohos.permission.INTERNET`。不用新建工程。

1. DevEco Studio → **Open** → 选 `packages/sdks/harmonyos/example`。不要打开 `wesurvey/`（HAR 库）。
2. 等右下角 Sync / ohpm install 结束。`import { WeSurvey } from '@wesurvey/app-sdk'` 应能解析。
3. Device Manager 启动 API 12+ 模拟器或接真机，顶部选中后 Run。
4. 应看到 URL 输入、Toggle（fullScreen）、Present、Dismiss、日志。example 已传入 `this.getUIContext()`。

常见失败：打开了 `wesurvey/` 而不是 `example/`；API 低于 12（没有 `openCustomDialog` / `ComponentContent`）；模拟器没网。

---

### 6.4 Flutter example

工程：`packages/sdks/flutter/example`，已含 `ios/`、`android/` 和 `wesurvey: path: ../`。本插件**只支持 iOS / Android**，不支持 macOS 桌面和 Chrome。`flutter devices` 里只有 `macos` / `chrome` 时，`flutter run` 会报 `No supported devices connected`。先把模拟器开机。

```bash
open -a Simulator
# 或：xcrun simctl boot "iPhone 17" && open -a Simulator
flutter emulators --launch Pixel_8_API_34   # Android，推荐 API 34，不要 Pixel 6 Pro API 32
cd packages/sdks/flutter/example
flutter pub get
flutter run -d iPhone
# 或
flutter run -d android
```

若没有 `ios/`、`android/`：`./create.sh`。丢掉重建：`./create.sh --force`（内部是官方 `flutter create`，并写回 README / `path: ../` / `lib/main.dart`）。不要 `-d chrome` / `-d macos`。

第一次 iOS：Xcode 可能弹出签名，选模拟器即可。第一次 Android：会编 Gradle，需已设 `ANDROID_HOME`。

应看到 AppBar「WeSurvey example」、URL、fullScreen 开关、Present、Dismiss、日志。

只跑插件单测、不启 UI：`cd packages/sdks/flutter && flutter test`。

---

### 6.5 React Native example

不要自己 `init`，也不要用 Expo Go。`App.tsx` 是界面源码；完整工程由脚本生成到 `example/host/`（不提交）。

```bash
cd packages/sdks/react-native/example
./create.sh
cd host
npx react-native run-ios
# 或
npx react-native run-android
```

`create.sh` 会：钉死的 `@react-native-community/cli@21.1.2 init --version 0.89.1` → `"@wesurvey/react-native": "file:../.."` → 写入配置好 `watchFolders` 与 `nodeModulesPaths` 的 `host/metro.config.js` → 覆盖 `App.tsx` → `npm install` / `pod install`。不要 `@latest`。指定模拟器：`npx react-native run-ios --simulator "iPhone 17"`。

- 运行时若报 `Cannot find module '@wesurvey/react-native'`，请用 `npx react-native start --reset-cache` 重启 Metro 后按 `r` 重载。
- Android 若报 `Unable to locate a Java Runtime`，先设置 `export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"`。
- `pod install` 必须能编到 `packages/sdks/ios/Sources/WeSurvey`（podspec 在包根 `WeSurveyRn.podspec`，通过 `ios/SDK/*.swift` 文件符号链接引入）。报找不到 Swift 源码 = file 路径没指到仓库里的 `packages/sdks/react-native`。丢掉重来：`./create.sh --force`。

Android 宿主 Manifest 需要 `INTERNET`（RN 模板一般已有）。

---

## 7. 手测场景（五端同一张表）

每端宿主启动后做一遍。打勾前先确认 present 的是 **https 填答链接**。

| # | 场景 | 操作 | 期望 | 备注 |
| --- | --- | --- | --- | --- |
| 1 | 默认半屏 | 关闭 fullScreen，Present | 竖屏从底部约 **80%** 高；日志 `loaded` | HarmonyOS 是全屏 Dialog 里铺半屏 Web |
| 2 | 横屏半屏 | 保持半屏，旋转设备 | 右侧约 **50%** 宽 | iOS ⌘← / ⌘→；Android 模拟器侧栏旋转 |
| 3 | 全屏 | 打开 fullScreen，Present | 铺满整屏；`loaded` | 先 Dismiss 掉上一扇 |
| 4 | 交卷自动关 | 普通结束页问卷，答完提交 | 日志 `submitted`（有 `answer_hash`）→ 窗关 → `dismissed` reason=`submitted` | |
| 5 | 抽奖 / 外链结束页 | 交卷后停在结束页 | `submitted` 的 `auto_close` 为 **false**，窗不关 | 要专用问卷 |
| 6 | 宿主关闭 | 半屏未关，点 Dismiss | `dismissed` reason=`host` | |
| 7 | 点遮罩 | 半屏，点问卷外暗色区域 | `dismissed` reason=`user` | `dismissOnBackdrop` 默认 true |
| 8 | 二次 present | 半屏未关再点 Present | 不替换当前窗；日志 `already_presented` | Flutter：`PlatformException` |
| 9 | 非法 scheme | URL 填 `http://example.com`，Present | 不弹窗；`unsupported_scheme` | |
| 10 | 空 URL | 输入框清空，Present | 不弹窗；`invalid_url` | |
| 11 | 改比例 | 临时把 configuration 改成竖屏 0.6 / 横屏 0.6 | 半屏约 60%；越界会被夹到 0.4–0.8 / 0.5–0.8 | 宿主无滑杆；单测已覆盖 clamp |
| 12 | JSBridge fixture | present https 上的 `bridge.html` | `loaded` / 页内按钮对应 `submitted` `dismissed` `failed` | 第 5 节 |

**建议最小集**（每端至少）：1、3、4、6、8、9。有抽奖问卷再补 5；改协议再补 12。

### 7.1 日志对照（普通交卷）

```text
loaded …
submitted {answer_hash=…, auto_close=true}   // 各端 payload 打印格式不同
dismissed {reason=submitted}
```

### 7.2 同步失败对照

```text
http://example.com     → unsupported_scheme
（空）                  → invalid_url
半屏未关再 Present     → already_presented
```

---

## 8. 端差异（手测时不要误判）

| 点 | 说明 |
| --- | --- |
| Flutter / RN | 没有 presenter 参数；**没有** HarmonyOS 端口 |
| Flutter / RN | 已呈现时的错误在 catch / reject 里，不一定是纯字符串，但 **code 仍是 snake_case** |
| HarmonyOS | 必须 `uiContext: this.getUIContext()`；呈现层永远是全屏 CustomDialog，半屏是内部布局 |
| Android | `present` 必须在主线程；任意 `Activity` 即可 |
| Android sample | 主题是 `Theme.WeSurveySample.Splash`，`installSplashScreen()` 之后才是白底表单 |
| iOS | 主线程、`UIViewController`；Cookie 非持久 |
| 全端 | 只加载 https；UA 带 `WeSurveySDK/0.1.0` |

---

## 9. 检查清单

环境

- [ ] 填答 https URL 已准备（普通结束页；可选抽奖/外链）
- [ ] 测 iOS：`xcodebuild -version`，Simulator 能开
- [ ] 测 Android：API 34 模拟器桌面可见，`adb devices` 为 `device`，Gradle 来自 wrapper 8.9
- [ ] 测 Flutter：`flutter doctor` 对应端无 error，`flutter devices` 有设备
- [ ] 测 HarmonyOS：DevEco API 12+ SDK 已装，`ohpm -v` 可用，有在线设备
- [ ] 测 RN：Node 18+，不要 Expo Go；iOS 则 `pod --version`

单测

- [ ] H5 `survey-app-sdk` + `app-embed-snippets`（`--runInBand`）
- [ ] iOS `xcodebuild test -scheme WeSurvey`
- [ ] Android `./gradlew :app-sdk:test`
- [ ] Flutter `flutter test`

宿主每端

- [ ] 启动后能看到 URL / fullScreen / Present / Dismiss / 日志
- [ ] 场景 1、3、4、6、8、9 通过
- [ ] （可选）2、5、7、11、12

---

## 10. 相关路径

| 用途 | 路径 |
| --- | --- |
| 协议 | `packages/sdks/protocol/README.md`、`protocol/schema.json` |
| fixtures | `packages/sdks/protocol/fixtures/` |
| 场景表 | 本文件第 7 节 |
| H5 | `apps/wesurvey-web/src/components/survey-app-sdk/` |
| 投放页片段 | `apps/wesurvey-web/src/routes/deliver/embedded/-components/app-embed-snippets.ts` |
| 产品文档 | `packages/docs/docs/developer/wj-zh/sdk/app.mdx` |
| iOS Example | `packages/sdks/ios/Examples/Host/` |
| Android sample | `packages/sdks/android/sample/` |
| Flutter example | `packages/sdks/flutter/example/` |
| RN example | `packages/sdks/react-native/example/` |
| HarmonyOS example | `packages/sdks/harmonyos/example/` |
