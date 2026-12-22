# @wesurvey/app-sdk

**English** | [简体中文](./README.zh-CN.md)

WeSurvey App embed SDK for HarmonyOS (HAR, API 12+).

## Installation

### Local HAR (available now)

```json5
{
  "dependencies": {
    "@wesurvey/app-sdk": "file:path/to/packages/sdks/harmonyos/wesurvey"
  }
}
```

### OHPM registry (Coming soon)

```bash
ohpm install @wesurvey/app-sdk
```

## Usage

```ets
import {
  WeSurvey,
  WeSurveyConfiguration,
  WeSurveyPresentationMode,
  WeSurveySession,
} from '@wesurvey/app-sdk';

const config = new WeSurveyConfiguration();
config.presentationMode = WeSurveyPresentationMode.HalfSheet; // or FullScreen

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

Loads `https` only and idempotently appends `wesurvey_sdk=1`. Host apps should declare `ohos.permission.INTERNET`.
