# WeSurvey App 嵌入协议

[English](./README.md) | **简体中文**

跨端契约。改本文件必须同步本目录 `schema.json`、`configuration.schema.json`、`errors.schema.json`、`fixtures/`、填答页 `apps/wesurvey-web/src/components/survey-app-sdk/` 与各原生封装。

## 宿主 API

```text
present({ url, configuration? }) -> Session
Session.dismiss()
Session.isPresented
onEvent(WeSurveyEvent)
```

同时只允许一个前台 Session。第二次 `present` 失败，错误码 `already_presented`。

## URL

原生在打开前幂等追加 `wesurvey_sdk=1`。填答页仅在该 query 存在且值为 `1` 时发消息。

## Configuration

未知字段忽略。

| 字段 | 默认 | 说明 |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` 或 `fullScreen` |
| `portraitHeightFraction` | `0.8` | 仅半屏，夹紧到 `0.4–0.8` |
| `landscapeWidthFraction` | `0.5` | 仅半屏，夹紧到 `0.5–0.8` |
| `dismissOnSubmit` | `true` | 收到 `submitted` 且 `auto_close !== false` 时关窗 |
| `dismissOnBackdrop` | `true` | 点击遮罩关闭 |
| `extraAllowedHosts` | `[]` | 额外放行的 https host；默认还包含当前 url.host |

## Event

```json
{
  "source": "wesurvey",
  "version": 1,
  "type": "loaded | submitted | dismissed | failed",
  "payload": {}
}
```

- `submitted.payload.answer_hash`：答卷 hash
- `submitted.payload.auto_close`：缺省视为 `true`；抽奖、外链结束页为 `false`
- `dismissed.payload.reason`：`user` \| `submitted` \| `host` \| `error`
- `failed.payload.code` / `message`

旧宿主忽略未知 `type`。

## 错误码

`invalid_url` \| `unsupported_scheme` \| `host_not_allowed` \| `already_presented` \| `missing_presenter` \| `load_failed`

同步校验用返回值或异常；加载失败走 `failed` 事件。

## JSBridge

通道顺序：

1. iOS `webkit.messageHandlers.WeSurvey.postMessage(event)`
2. Android `WeSurvey.postMessage(JSON.stringify(event))`
3. HarmonyOS `javaScriptProxy` / `registerJavaScriptProxy` 对象 `WeSurvey`，方法 `postMessage`。呈现层用全屏 CustomDialog 叠半屏或全屏 Web，以支持横屏右侧与 `fullScreen`。
4. `parent.postMessage(event, origin)` 仅调试

## UA

WebView UA 追加 `WeSurveySDK/0.1.0`。UA 仅携带版本号用于服务端日志与问题排查；运行期能力判断使用 `window.__WESURVEY_SDK__`。

## 能力声明（预留）

为了让填答页能在不同版本 SDK 和 Tier 3 自定义适配层之间优雅降级（无需异步双向握手），宿主可在文档启动时（页面脚本执行前）注入只读对象：

```js
window.__WESURVEY_SDK__ = {
  protocolVersion: 1,
  sdkVersion: "0.1.0",
  capabilities: []
};
```

- **缺省语义**：对象不存在时视为 `capabilities: []`（仅支持 v1 四个基础事件：`loaded`、`submitted`、`dismissed`、`failed`）。
- **向前兼容**：未知能力标识必须忽略。
- **不新增散落全局函数**：后续 H5 → Native 指令继续统一通过 `WeSurvey.postMessage(event)` 投递。
- **预留扩展点**（`0.1.0` 不强制要求实现）：
  - `external_nav`：宿主接管外链 / DeepLink 跳转决策，而不是无条件拦截非白名单域名。
  - `file_upload`：宿主桥接 `<input type="file">` / 拍照 / 系统权限弹窗。
- 后续若扩展内嵌视图（inline）形态，建议将 WebView + Bridge 的 **Container** 与弹窗外壳 **Presenter** 解耦，复用同一套内核。

## 机器可读 Schema 与一致性用例

- 事件 Schema：[`schema.json`](./schema.json)
- 配置 Schema：[`configuration.schema.json`](./configuration.schema.json)
- 错误码 Schema：[`errors.schema.json`](./errors.schema.json)
- Golden 事件：`fixtures/events/{loaded,submitted,dismissed,failed}.json`
- 共享测试向量：
  - [`fixtures/url-cases.json`](./fixtures/url-cases.json)
  - [`fixtures/allowlist-cases.json`](./fixtures/allowlist-cases.json)
  - [`fixtures/clamp-cases.json`](./fixtures/clamp-cases.json)
- 交互式桥接契约页：[`fixtures/bridge.html`](./fixtures/bridge.html)
