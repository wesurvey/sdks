# WeSurvey App 嵌入 SDK

[English](./README.md) | **简体中文**

在宿主 App 中通过 `WeSurvey.present` 打开腾讯问卷填答页，支持半屏（默认竖屏底部 80%、横屏右侧 50%）与全屏（`fullScreen`），交卷后通过 JSBridge 通知宿主。

## 各端总览

| 端 | 实现方式 | 最低要求 | 文档 | 示例工程 |
| --- | --- | --- | --- | --- |
| iOS | Swift Package（原生） | iOS 13+, Swift 5.7 | [ios/README.zh-CN.md](./ios/README.zh-CN.md) | [ios/Examples/Host/README.zh-CN.md](./ios/Examples/Host/README.zh-CN.md) |
| Android | Kotlin 库（原生） | minSdk 21, compileSdk 34 | [android/README.zh-CN.md](./android/README.zh-CN.md) | [android/sample/README.zh-CN.md](./android/sample/README.zh-CN.md) |
| HarmonyOS | HAR（CustomDialog + Web） | API 12+ | [harmonyos/README.zh-CN.md](./harmonyos/README.zh-CN.md) | [harmonyos/example/README.zh-CN.md](./harmonyos/example/README.zh-CN.md) |
| Flutter | 薄封装原生（无 WebView） | Flutter 3.16+, Dart 3 | [flutter/README.zh-CN.md](./flutter/README.zh-CN.md) | [flutter/example/README.zh-CN.md](./flutter/example/README.zh-CN.md) |
| React Native | 薄封装原生（不支持 Expo Go） | RN 0.73+ | [react-native/README.zh-CN.md](./react-native/README.zh-CN.md) | [react-native/example/README.zh-CN.md](./react-native/example/README.zh-CN.md) |
| Web | 零依赖 `iframe` 嵌入（`embedSystem`） | 现代浏览器 | [web/README.zh-CN.md](./web/README.zh-CN.md) | [web/example/README.zh-CN.md](./web/example/README.zh-CN.md) |

> 根目录不放 `package.json`（原生 SDK 不进 pnpm）。当前版本 **`0.1.0`**（MIT）：**本地路径引入**已可用，**中心化仓库安装**（SPM / Maven Central / OHPM / pub.dev / npm）**Coming soon**。

## 统一 API

```text
WeSurvey.present(...) -> Session
Session.dismiss()
onEvent: loaded | submitted | dismissed | failed
```

| 配置项 | 默认值 | 说明 |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` 或 `fullScreen` |
| `portraitHeightFraction` | `0.8` | 竖屏半屏高度比例，夹紧到 `0.4..0.8` |
| `landscapeWidthFraction` | `0.5` | 横屏半屏宽度比例，夹紧到 `0.5..0.8` |
| `dismissOnSubmit` | `true` | 普通交卷后自动关闭（受 `auto_close` 控制） |
| `dismissOnBackdrop` | `true` | 半屏点击遮罩关闭 |
| `extraAllowedHosts` | `[]` | 除问卷域名外额外放行的域名 |

## 安全与约束

- 仅加载 **https**，SDK 幂等追加 `wesurvey_sdk=1`（填答页仅在该参数为 `1` 时发 JSBridge）
- 默认仅放行当前问卷 host，可通过 `extraAllowedHosts` 扩展
- 同一时刻只允许一个前台 Session，重复 `present` 返回 `already_presented`
- iOS Cookie 使用非持久 `WKWebsiteDataStore`；不开 `allowFileAccess`；SSL 失败走 `failed` 事件
- Android 使用透明 `WeSurveyActivity` 承载 WebView，支持附件选择（`onShowFileChooser`）、视频全屏（`onShowCustomView`）以及运行时媒体/定位权限回调，且不要求宿主为 `FragmentActivity`；若问卷包含拍照、录音或定位题，宿主需自行在 `AndroidManifest.xml` 中声明对应权限。

## 相关文档

- 协议规范：[protocol/README.zh-CN.md](./protocol/README.zh-CN.md)（含 `schema.json`、`configuration.schema.json`、`errors.schema.json` 与 `fixtures/`）
- 面向工程师与 AI 的适配指南：[ADAPTATION_GUIDE.zh-CN.md](./ADAPTATION_GUIDE.zh-CN.md)
- 环境安装、单测、启动与手测场景表：[TESTING.md](./TESTING.md)
- 产品文档：`packages/docs/docs/developer/wj-zh/sdk/app.mdx`
