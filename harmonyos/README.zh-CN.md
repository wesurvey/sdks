# WeSurvey HarmonyOS SDK

[English](./README.md) | **简体中文**

通过 `WeSurvey.present` 在 HarmonyOS 应用内以半屏（竖屏底部 80%、横屏右侧 50%）或全屏方式打开填答页。内部采用 API 12+ `openCustomDialog` + `Web` 实现，并自动处理状态栏与导航条安全区。

- **要求**：API 12+（`5.0.0(12)`），phone / tablet
- **包名**：`@wesurvey/app-sdk`
- **约束**：仅加载 `https`；须传入页面 `UIContext`；需声明 `ohos.permission.INTERNET`（HAR 已声明，宿主建议同步声明）
- **相关**：[协议](../protocol/README.zh-CN.md) · [测试与场景表](../TESTING.md) · [Example 说明](example/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

宿主模块 `oh-package.json5`（注意指向 `wesurvey` 层，不要指向 `harmonyos` 根目录）：

```json5
{
  "dependencies": {
    "@wesurvey/app-sdk": "file:相对路径/packages/sdks/harmonyos/wesurvey"
  }
}
```

然后执行：

```bash
ohpm install
```

### 方式二：OHPM 中心仓（Coming soon）

```bash
ohpm install @wesurvey/app-sdk
```

## 快速使用

在 `@Component` 页面中调用：

```ets
import {
  WeSurvey,
  WeSurveyConfiguration,
  WeSurveyPresentationMode,
  WeSurveySession,
} from '@wesurvey/app-sdk';

const config = new WeSurveyConfiguration();
config.presentationMode = WeSurveyPresentationMode.HalfSheet; // 或 FullScreen

try {
  const session: WeSurveySession = WeSurvey.present({
    uiContext: this.getUIContext(),
    url: 'https://example.com/s2/{sid}/{hash}/',
    configuration: config,
    onEvent: (event) => {
      // event.type: loaded | submitted | dismissed | failed
      // event.payload?: { answer_hash, auto_close, reason, code, message }
    },
  });
  // 需要时主动关闭：session.dismiss();
} catch (error) {
  // WeSurveyException.code: invalid_url / unsupported_scheme / already_presented / ...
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
| `extraAllowedHosts` | `[]` | 额外允许加载的域名 |

SDK 会幂等追加 `wesurvey_sdk=1`。重复 `present` 抛 `already_presented`。

## 权限与能力说明

SDK 默认仅声明 `ohos.permission.INTERNET`，**不会**向宿主强行注入敏感权限。基础题型与附件上传（基于系统 `PhotoViewPicker` / `DocumentViewPicker` / `cameraPicker`）开箱即用，无需额外配置。

仅当你的问卷用到以下题型时，才需要在宿主模块的 `src/main/module.json5` 中声明对应权限；SDK 会在运行时自动检测声明情况并在需要时弹窗申请：

| 问卷能力 | 宿主 `module.json5` 需声明的权限 |
| --- | --- |
| 定位题（GPS） | `ohos.permission.APPROXIMATELY_LOCATION`（如需精确定位可一并声明 `ohos.permission.LOCATION`，且**必须**与 `APPROXIMATELY_LOCATION` 同时声明） |
| H5 实时拍照 / 视频采集（WebRTC） | `ohos.permission.CAMERA` |
| H5 实时录音采集 | `ohos.permission.MICROPHONE` |
| 附件 / 图片 / 视频上传 | 无需额外声明（走系统选择器，已自动处理取消及无相机兜底） |

配置示例（`entry/src/main/module.json5`）：

```json5
"requestPermissions": [
  { "name": "ohos.permission.INTERNET" },
  {
    "name": "ohos.permission.APPROXIMATELY_LOCATION",
    "reason": "$string:location_reason",
    "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
  },
  {
    "name": "ohos.permission.LOCATION",
    "reason": "$string:location_reason",
    "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
  }
]
```

> **模拟器提示**：当前部分 HarmonyOS 模拟器的 ArkWeb 不支持创建 WebGL 上下文（会导致基于 WebGL 的地图无法渲染）且未内置系统相机应用，地图定位与拍照功能请以真机验证为准。

## 运行 Example

DevEco Studio → **Open** → 选中 `packages/sdks/harmonyos/example`（不要打开 `wesurvey/`），等待 Sync 完成后选 API 12+ 模拟器或真机运行。详细步骤见 [example/README.zh-CN.md](example/README.zh-CN.md)。
