# WeSurvey React Native example

[English](./README.md) | **简体中文**

单屏 React Native 示例。界面源码在 `App.tsx`，仓库不提交庞大的 RN 模板，`./create.sh` 会用钉死版本的官方 CLI 生成 gitignore 的 `host/` 工程并自动挂载 `@wesurvey/react-native` 与 `metro.config.js`。

> 不要使用 Expo Go，不支持 Web。修改界面请改本目录 `App.tsx`（不要只改 `host/App.tsx`）。

## 启动

### 1. 生成宿主工程（只需一次）

要求 Node 18+；跑 iOS 需 Xcode + CocoaPods（`brew install cocoapods`）；跑 Android 需 Android Studio + API 34 模拟器。

```bash
cd packages/sdks/react-native/example
./create.sh
```

脚本会执行：
- 使用钉死的 `@react-native-community/cli@21.1.2 init --version 0.89.1` 生成 `host/`
- 添加 `"@wesurvey/react-native": "file:../.."` 依赖
- 写入配置好 `watchFolders` 与 `nodeModulesPaths` 的 `host/metro.config.js`
- 复制本目录 `App.tsx` 到 `host/App.tsx`
- 执行 `npm install`（macOS 上同步执行 `pod install`）

### 2. 运行

```bash
cd packages/sdks/react-native/example/host

# iOS（可指定模拟器：--simulator "iPhone 17"）
npx react-native run-ios

# Android（macOS 若报 Unable to locate a Java Runtime，先设置 JAVA_HOME）
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
npx react-native run-android
```

重建 `host/`：`cd packages/sdks/react-native/example && ./create.sh --force`。

## 手测步骤

1. 填入填答页 `https` 链接（形如 `https://<站点>/s2/{sid}/{hash}/`，无需手写 `wesurvey_sdk=1`）。
2. 关闭 `fullScreen` 后点 **Present**：竖屏底部约 80% 高度。
3. 半屏时旋转模拟器：横屏右侧约 50% 宽度。
4. 打开 `fullScreen` 后点 **Present**：铺满整屏。
5. 提交普通问卷：日志依次输出 `submitted`、关闭窗口、`dismissed`（抽奖/外链结束页不会自动关）。
6. 弹窗未关时再次 **Present**：Promise reject，code 为 `already_presented`。
7. 输入 `http://example.com` 点 **Present**：`unsupported_scheme`。
8. 点 **Dismiss** 或半屏遮罩：`dismissed`。

## 常见问题

- **`Error: Cannot find module '@wesurvey/react-native'`**：检查 `host/metro.config.js` 是否包含 `watchFolders` 与 `nodeModulesPaths`。若是修改配置前就启动的 Metro，需 `Ctrl+C` 停止后重新执行 `npx react-native start --reset-cache`，再在模拟器按 `r` 重载。
- **Android 报 `Unable to locate a Java Runtime`**：设置 `JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"`（可写入 `~/.zshrc`）。
- **iOS `pod install` 或编译找不到 `WeSurveySession`**：确认 `packages/sdks/react-native/ios/SDK/*.swift` 是指向 `../../../ios/Sources/WeSurvey/*.swift` 的文件符号链接，且依赖路径指向仓库内的 `packages/sdks/react-native`。
- **Android 编译报 `Unresolved reference 'sdk'`**：不要绕过 `packages/sdks/react-native/android/build.gradle` 里的 `projectDir.canonicalFile` 软链解析逻辑。
- **Android CMake 报 `WeSurveySpec.h` not found**：若改动过 `package.json` 或依赖，删除 `host/android/build/generated/autolinking`、`host/android/app/build/generated/autolinking`、`host/android/app/.cxx` 后重跑。
