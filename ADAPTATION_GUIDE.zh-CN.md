# WeSurvey App 嵌入适配指南

[English](./ADAPTATION_GUIDE.md) | **简体中文**

本指南定义如何为更多框架、UI 工具集或自定义容器适配 WeSurvey App 嵌入能力，既面向工程师，也可直接交给 AI 编程助手执行。

> **唯一真源**：本文档不重复复制字段表、Schema 或事件示例 JSON。所有契约细节一律以 [`protocol/`](./protocol/) 为准。

## 1. 支持层级

| 层级 | 平台 / 框架 | 维护方式 |
| --- | --- | --- |
| **Tier 1（原生内核）** | iOS（`UIKit`）、Android（`Kotlin`）、HarmonyOS（`ArkTS`） | 官方维护；统一负责安全校验、JSBridge、WebView 容器与系统能力 |
| **Tier 2（主流跨端薄封装）** | Flutter、React Native（及按需补充的 SwiftUI / Compose 语法糖、Expo Config Plugin） | 官方维护；只做桥接转发，不写 WebView 逻辑 |
| **Tier 3（长尾栈 / 自定义容器）** | uni-app / uni-app x、Capacitor / Cordova、KMP、.NET MAUI、Tauri Mobile、桌面 / 嵌入式 WebView、自研混合容器 | 业务方 / 社区按本指南 + `protocol/` 自助生成 |

## 2. 决策树：选择路径 A 还是路径 B

写代码前先确定目标运行时属于哪一条路径：

### 路径 A — 薄封装官方原生内核（推荐）

只要目标框架能调用 iOS / Android / HarmonyOS 原生代码（如 uni-app 原生插件 / UTS、Capacitor、Cordova、.NET MAUI、KMP、Flutter/RN 鸿蒙端、SwiftUI、Jetpack Compose），一律走路径 A。

- **架构**：直接把 `present`、`dismiss`、`isPresented`、配置与事件转发到 Tier 1 官方原生 SDK。
- **硬性禁令**：**禁止**在封装层再创建 WebView，**禁止**重复实现 URL 校验、域名白名单、比例夹紧或 JSBridge 解析。
- **参考实现**：
  - `packages/sdks/flutter/`（MethodChannel + EventChannel 薄封装）
  - `packages/sdks/react-native/`（NativeModules + NativeEventEmitter 薄封装）

### 路径 B — 对着协议从零实现容器（兜底）

仅当目标系统 / 运行时没有可用的 Tier 1 原生内核时使用（如桌面端 WebView、嵌入式容器、完全自研浏览器宿主）。

- **架构**：基于平台 WebView 实现最小 `present` / `dismiss` / `isPresented` / `onEvent` 接口，严格对齐 `protocol/`。
- **建议解耦**：将 WebView + Bridge 的 **Container** 与半屏/全屏弹窗外壳 **Presenter** 分离，便于未来扩展内嵌视图模式。
- **参考实现**：
  - `packages/sdks/ios/Sources/WeSurvey/`
  - `packages/sdks/android/app-sdk/src/main/java/cn/wesurvey/sdk/`
  - `packages/sdks/harmonyos/wesurvey/src/main/ets/wesurvey/`
- **填答页消费侧**：`apps/wesurvey-web/src/components/survey-app-sdk/`

## 3. 权威契约索引

不要凭记忆猜默认值或字段名，直接读以下文件：

| 内容 | 唯一真源文件 |
| --- | --- |
| 协议说明、JSBridge 通道、能力声明约定 | [`protocol/README.zh-CN.md`](./protocol/README.zh-CN.md) |
| 事件 JSON Schema | [`protocol/schema.json`](./protocol/schema.json) |
| 配置 JSON Schema（类型、默认值、夹紧范围） | [`protocol/configuration.schema.json`](./protocol/configuration.schema.json) |
| 错误码及同步 / 事件投递语义 | [`protocol/errors.schema.json`](./protocol/errors.schema.json) |
| Golden 事件 JSON | `protocol/fixtures/events/{loaded,submitted,dismissed,failed}.json` |
| 共享测试向量 | `protocol/fixtures/{url,allowlist,clamp}-cases.json` |
| 交互式 JSBridge 契约页 | [`protocol/fixtures/bridge.html`](./protocol/fixtures/bridge.html) |

## 4. 不可协商的红线

### 安全与兼容性（`MUST`）

- **必须**仅放行 `https` 填答链接（拒绝 `http`、`file`、`javascript`、空字符串等），并幂等追加 `wesurvey_sdk=1`。
- **必须**默认仅放行当前问卷 `url.host` 与 `extraAllowedHosts`（忽略大小写精确匹配，不隐式放行子域名；允许 `about:` 与 `blob:`）。
- **必须**保证同一时刻只有一个前台 `Session`；重复调用 `present` 必须同步失败并返回 `already_presented`，不得替换当前弹窗。
- **必须**使用 `protocol/errors.schema.json` 中定义的 `snake_case` 错误码。
- **必须**忽略未知配置字段、未知事件 `type` 与未知能力标识（保证向前兼容）。
- **必须**在 SSL 校验失败时取消加载并抛出 `failed`（`load_failed`），严禁忽略或跳过证书校验。
- **必须**在 WebView User-Agent 追加 `WeSurveySDK/<version>`（UA 仅带版本号；运行期可选能力声明通过 `window.__WESURVEY_SDK__` 实现，见 `protocol/README.zh-CN.md`）。
- **必须**同时支持 `halfSheet`（竖屏底部、横屏右侧）与 `fullScreen`。
- **必须**在 `dismiss`、渲染进程崩溃或致命加载错误时释放 Session，避免后续 `present` 卡死在 `already_presented`。

### 禁止项（`MUST NOT`）

- **禁止**在 SDK 中写死 `wj.qq.com` 或任何线上问卷域名。
- **禁止**开启 WebView 的 `allowFileAccess` / `allowContentAccess`。
- **禁止**在路径 A 薄封装里再套一层 WebView。
- **禁止**在调用 `present` 之前初始化 WebView 或发起网络请求（满足隐私合规延迟初始化要求）。
- **禁止**在 SDK 内置业务策略或重 UI（频控、离开挽留弹窗、营销弹窗、埋点上报、重度主题系统），应通过事件或回调交给宿主决定。

## 5. 已知平台坑清单

适配时重点检查：

- **iOS / CocoaPods**：CocoaPods 不会编译 podspec 目录外的源码。外部接入优先依赖已发布的 Pod / SPM 包；本仓库内开发需使用**文件**符号链接（目录链接或 `../` glob 都会失败）。上架 App Store 需补齐 `PrivacyInfo.xcprivacy`。
- **Android 容器与附件上传**：普通 `Dialog` 无法接收宿主 `ActivityResult`，因此无法拉起附件题、拍照及权限请求。若目标 App 需要附件 / 音视频 / 定位题，应改用 Fragment 或轻量透明 Activity 承载 `WebChromeClient`（并处理 Edge-to-Edge `WindowInsets` 与软键盘）。
- **Android Proguard / R8**：需保留 JSBridge 类及 `@JavascriptInterface` 方法签名（参考 `packages/sdks/android/app-sdk/consumer-rules.pro`）。
- **React Native 新版本**：使用 `reactContext.currentActivity`（新版已移除 `ReactContextBaseJavaModule.currentActivity`）；monorepo 软链场景下，Gradle 引用源码路径需先通过 `projectDir.canonicalFile` 解析。
- **HarmonyOS**：使用全屏 `CustomDialog` / `ComponentContent` 叠加 `Web`（禁止用空 `bindSheet`）。显式传入 `uiContext`，直接以目标 URL 作为 `Web({ src })`，并监听 `avoidAreaChange` 避让状态栏、挖孔区、导航条与软键盘。
- **Cookie 与缓存隔离**：明确并文档化存储/Cookie 语义，避免不同账号或宿主 WebView 的登录态意外串态。
- **仓库约束**：不要在 `packages/sdks/` 根目录放 `package.json`（原生 SDK 不进 pnpm）。

## 6. 验收清单

满足以下全部适用项才算适配完成：

1. **一致性单测**
   - 路径 A：mock 原生桥，验证 `url`、`presentationMode`、比例、`dismissOnSubmit`、`dismissOnBackdrop`、`extraAllowedHosts` 原样透传，错误码保持 `snake_case`。
   - 路径 B：自动化测试必须跑通以下全部用例：
     - `protocol/fixtures/url-cases.json`
     - `protocol/fixtures/allowlist-cases.json`
     - `protocol/fixtures/clamp-cases.json`
     - `protocol/fixtures/events/{loaded,submitted,dismissed,failed}.json`
2. **JSBridge 契约联调**
   - 将 `protocol/fixtures/bridge.html` 部署到可信 `https` 站点（禁止 `file://` 或自签证书）。
   - 验证点击按钮依次收到 `loaded`、`submitted`（`auto_close: true`）、`dismissed`、`failed`。
3. **宿主手测场景**
   - 至少完成 [`TESTING.md`](./TESTING.md) 第 7 节最小集合：**1、3、4、6、8、9**（涉及抽奖/外链结束页补测 **5**；涉及布局或协议改动补测 **2、7、11、12**）。

## 7. 可直接复制给 AI 的 Prompt 模板

替换尖括号内容后直接发给 AI 编程助手：

```text
请为 <目标框架 / 平台> 实现 WeSurvey App 嵌入适配层。

请严格遵循以下文件：
1. 规则与路径选择：packages/sdks/ADAPTATION_GUIDE.zh-CN.md
   - 若目标框架能调用 iOS / Android / HarmonyOS 原生代码，必须走路径 A（薄封装官方原生 SDK）。
   - 仅当没有可用的 Tier 1 原生内核时，才走路径 B（按协议从零实现容器）。
2. 权威协议真源：packages/sdks/protocol/
   - README.zh-CN.md、schema.json、configuration.schema.json、errors.schema.json、fixtures/
3. 参考实现：
   - 路径 A：packages/sdks/flutter/ 或 packages/sdks/react-native/
   - 路径 B：packages/sdks/ios/Sources/WeSurvey/ 或 packages/sdks/android/app-sdk/ 或 packages/sdks/harmonyos/wesurvey/
4. 验收要求：
   - 跑通适用的 protocol/fixtures/*.json 用例。
   - 说明如何用 https 上的 protocol/fixtures/bridge.html 联调，并输出 TESTING.md 第 7 节最小场景（1、3、4、6、8、9）的自测结果。

不要新增业务 UI、硬编码域名，或在路径 A 薄封装中再套一层 WebView。
```
