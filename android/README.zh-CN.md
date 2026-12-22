# WeSurvey Android SDK

[English](./README.md) | **简体中文**

通过 `WeSurvey.present` 在 Android App 内以半屏（竖屏底部 80%、横屏右侧 50%）或全屏方式打开填答页。

- **要求**：minSdk 21，compileSdk 34（任意 `Activity` 即可，支持 Kotlin / Java）
- **约束**：仅加载 `https`；须在主线程调用；库已声明 `INTERNET` 权限（宿主自动 merge）；内部使用透明 `WeSurveyActivity`，支持附件上传、视频全屏及按宿主清单按需申请运行时权限（不要求 `FragmentActivity`）
- **相关**：[协议](../protocol/README.zh-CN.md) · [测试与场景表](../TESTING.md) · [Sample 说明](sample/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

宿主 `settings.gradle.kts`：

```kotlin
include(":wesurvey-app-sdk")
project(":wesurvey-app-sdk").projectDir =
    file("相对或绝对路径/packages/sdks/android/app-sdk")
```

宿主 `app/build.gradle.kts`：

```kotlin
dependencies {
    implementation(project(":wesurvey-app-sdk"))
}
```

### 方式二：Maven Central（Coming soon）

```kotlin
dependencies {
    implementation("cn.wesurvey:app-sdk:0.1.0")
}
```

> 发布前也可在 `packages/sdks/android` 执行 `./gradlew :app-sdk:publishToMavenLocal` 进行本地 Maven 联调。

## 快速使用

### Kotlin

```kotlin
import cn.wesurvey.sdk.WeSurvey
import cn.wesurvey.sdk.WeSurveyConfiguration
import cn.wesurvey.sdk.WeSurveyException
import cn.wesurvey.sdk.WeSurveyPresentationMode

val config = WeSurveyConfiguration(
    presentationMode = WeSurveyPresentationMode.HalfSheet, // 或 FullScreen
)

try {
    val session = WeSurvey.present(
        this, // Activity，主线程调用
        "https://example.com/s2/{sid}/{hash}/",
        config,
    ) { event ->
        when (event.type) {
            "loaded" -> Unit
            "submitted" -> Log.d("WeSurvey", "${event.answerHash} ${event.autoClose}")
            "dismissed" -> Log.d("WeSurvey", event.reason ?: "")
            "failed" -> Log.w("WeSurvey", event.errorCode ?: "")
        }
    }
    // 需要时主动关闭：session.dismiss()
} catch (error: WeSurveyException) {
    Log.w("WeSurvey", error.code) // invalid_url / unsupported_scheme / already_presented / ...
}
```

### Java

```java
WeSurveyConfiguration config = new WeSurveyConfiguration(WeSurveyPresentationMode.FullScreen);
try {
    WeSurveySession session = WeSurvey.present(
        this, "https://example.com/s2/{sid}/{hash}/", config,
        event -> Log.d("WeSurvey", event.getType())
    );
} catch (WeSurveyException error) {
    Log.w("WeSurvey", error.getCode());
}
```

## 配置项（`WeSurveyConfiguration`）

| 属性 | 默认值 | 说明 |
| --- | --- | --- |
| `presentationMode` | `HalfSheet` | `HalfSheet` / `FullScreen` |
| `portraitHeightFraction` | `0.8` | 竖屏半屏高度比例，夹紧到 `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | 横屏半屏宽度比例，夹紧到 `0.5..0.8` |
| `dismissOnSubmit` | `true` | 交卷后是否自动关闭 |
| `dismissOnBackdrop` | `true` | 半屏点击遮罩是否关闭 |
| `extraAllowedHosts` | `emptyList()` | 额外允许加载的域名 |

SDK 会幂等追加 `wesurvey_sdk=1`。不在主线程调用抛 `load_failed`；`Activity` 正在销毁抛 `missing_presenter`。

## 权限与能力说明

SDK 默认仅声明 `INTERNET`（自动 merge），**不会**向宿主强行注入敏感权限。基础题型、附件上传与视频全屏开箱即用，无需宿主额外配置。

仅当你的问卷用到以下能力时，才需要在宿主 `AndroidManifest.xml` 中声明对应权限；SDK 会在运行时自动检测并在已声明时才弹窗申请：

| 问卷能力 | 宿主 `AndroidManifest.xml` 需声明的权限 |
| --- | --- |
| 定位题（GPS） | `android.permission.ACCESS_FINE_LOCATION` 和/或 `android.permission.ACCESS_COARSE_LOCATION` |
| H5 实时拍照 / 视频采集（WebRTC） | `android.permission.CAMERA` |
| H5 实时录音采集 | `android.permission.RECORD_AUDIO` |
| 附件上传 / 视频全屏 | 无需额外声明 |

> **WebView 版本提示**：问卷音视频播放控件（Video.js 10）样式依赖 CSS `@layer`，需要 Android System WebView（Chromium）**99+**；如模拟器自带旧版 WebView 95，请升级模拟器镜像或 WebView。

## 运行 Sample 与单测

使用 Android Studio 打开 `packages/sdks/android`（Gradle 选用 **wrapper 8.9**，不要用 Studio 自带 Gradle 9），选 **sample** 运行。

命令行（macOS 可用 Android Studio 自带 JBR）：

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
