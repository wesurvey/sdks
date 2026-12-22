# @wesurvey/app-sdk

[English](./README.md) | **简体中文**

WeSurvey App 嵌入 SDK（HarmonyOS HAR，API 12+）。

## 安装

### 本地引入（当前可用）

```json5
{
  "dependencies": {
    "@wesurvey/app-sdk": "file:相对路径/packages/sdks/harmonyos/wesurvey"
  }
}
```

### OHPM 中心仓（Coming soon）

```bash
ohpm install @wesurvey/app-sdk
```

## 使用

```ets
import {
  WeSurvey,
  WeSurveyConfiguration,
  WeSurveyPresentationMode,
  WeSurveySession,
} from '@wesurvey/app-sdk';

const config = new WeSurveyConfiguration();
config.presentationMode = WeSurveyPresentationMode.HalfSheet; // 或 FullScreen

const session: WeSurveySession = WeSurvey.present({
  uiContext: this.getUIContext(),
  url: 'https://example.com/s2/{sid}/{hash}/',
  configuration: config,
  onEvent: (event) => {
    // event.type: loaded | submitted | dismissed | failed
  },
});

// session.dismiss();
```

仅加载 `https`，SDK 自动幂等追加 `wesurvey_sdk=1`。宿主需声明 `ohos.permission.INTERNET`。
