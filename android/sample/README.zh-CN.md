# WeSurvey Android Sample（`:sample`）

[English](./README.md) | **简体中文**

单屏 Android 示例工程（与 `:app-sdk` 同属 `packages/sdks/android` Gradle 工程），包含 URL 输入、`fullScreen` 开关、Present、Dismiss 与事件日志。

## 启动

### Android Studio

1. 安装 [Android Studio](https://developer.android.com/studio)，在 SDK Manager 安装 **Android SDK 34** 及对应系统镜像。
2. **Open** 选中 `packages/sdks/android`（含 `settings.gradle.kts` 的目录，不要只打开 `sample/`）。
3. **Settings → Build, Execution, Deployment → Build Tools → Gradle**：将 **Use Gradle from** 设为 **gradle-wrapper.properties file**（Gradle 8.9，勿用 Studio 自带 Gradle 9）。
4. 点击 **Sync Project with Gradle Files** 等待完成。
5. 在 Device Manager 启动 **API 34** 模拟器（不要用 Pixel 6 Pro API 32，macOS 上容易整屏假黑），等到桌面后选 **sample** 运行。

### 命令行

macOS 若未配置 `JAVA_HOME`（报 `Unable to locate a Java Runtime`），可直接使用 Android Studio 自带 JBR：

```bash
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
export ANDROID_HOME="$HOME/Library/Android/sdk"
cd packages/sdks/android

# 安装并启动示例
./gradlew :sample:installDebug
adb shell am start -n cn.wesurvey.sdk.sample/.MainActivity

# 运行 SDK 单测
./gradlew :app-sdk:test
```

## 手测步骤

1. 填入填答页 `https` 链接（形如 `https://<站点>/s2/{sid}/{hash}/`，无需手写 `wesurvey_sdk=1`）。
2. 关闭 `fullScreen` 后点 **Present**：竖屏底部约 80% 高度。
3. 半屏时旋转模拟器：横屏右侧约 50% 宽度。
4. 打开 `fullScreen` 后点 **Present**：铺满整屏。
5. 提交普通问卷：日志依次输出 `submitted`、关闭窗口、`dismissed`（抽奖/外链结束页不会自动关）。
6. 弹窗未关时再次 **Present**：日志输出 `already_presented`。
7. 输入 `http://example.com` 点 **Present**：日志输出 `unsupported_scheme`。
8. 点 **Dismiss** 或半屏遮罩：日志输出 `dismissed`。

## 常见问题

| 现象 | 处理 |
| --- | --- |
| Run 按钮灰色（Sync 提示） | 等待或重新执行 Sync Project with Gradle Files |
| Run 按钮灰色（No target device / offline） | 启动 API 34 模拟器并等到桌面 |
| Run 配置变成 Current File | 下拉框切回 **sample** |
| `Unable to locate a Java Runtime` | 设置 `JAVA_HOME` 指向 Android Studio JBR（见上方命令） |
| 模拟器整机黑屏（无状态栏） | 解锁电源键 / Cold Boot / 换 API 34 / Graphics 改 SwiftShader；Logcat 无 `AndroidRuntime` FATAL 并非崩溃 |

- **还原示例**：`:sample` 与 `:app-sdk` 共用 Gradle 8.9 / AGP 8.7.3，不要 New Project 重建。编坏了执行 `cd packages/sdks/android && ./gradlew clean && git checkout -- sample`。
