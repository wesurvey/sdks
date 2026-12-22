# WeSurvey App Embed Protocol

**English** | [简体中文](./README.zh-CN.md)

Cross-platform contract. Any change here must stay in sync with `schema.json`, `configuration.schema.json`, `errors.schema.json`, `fixtures/`, the fill page (`apps/wesurvey-web/src/components/survey-app-sdk/`), and all native wrappers.

## Host API

```text
present({ url, configuration? }) -> Session
Session.dismiss()
Session.isPresented
onEvent(WeSurveyEvent)
```

Only one foreground `Session` is allowed at a time. A second `present` call fails with `already_presented`.

## URL

Native SDKs idempotently append `wesurvey_sdk=1` before loading. The fill page emits bridge messages only when this query parameter equals `1`.

## Configuration

Unknown fields are ignored.

| Field | Default | Description |
| --- | --- | --- |
| `presentationMode` | `halfSheet` | `halfSheet` or `fullScreen` |
| `portraitHeightFraction` | `0.8` | Half-sheet only; clamped to `0.4–0.8` |
| `landscapeWidthFraction` | `0.5` | Half-sheet only; clamped to `0.5–0.8` |
| `dismissOnSubmit` | `true` | Auto-dismiss on `submitted` when `auto_close !== false` |
| `dismissOnBackdrop` | `true` | Dismiss when tapping the backdrop |
| `extraAllowedHosts` | `[]` | Additional allowed HTTPS hosts (current `url.host` is always included) |

## Event

```json
{
  "source": "wesurvey",
  "version": 1,
  "type": "loaded | submitted | dismissed | failed",
  "payload": {}
}
```

- `submitted.payload.answer_hash`: submitted answer hash
- `submitted.payload.auto_close`: defaults to `true`; `false` for lottery or external-link end pages
- `dismissed.payload.reason`: `user` | `submitted` | `host` | `error`
- `failed.payload.code` / `message`

Older hosts ignore unknown `type` values.

## Error Codes

`invalid_url` | `unsupported_scheme` | `host_not_allowed` | `already_presented` | `missing_presenter` | `load_failed`

Synchronous validation errors are returned or thrown; loading errors are emitted as `failed` events.

## JSBridge

Channel order:

1. iOS: `webkit.messageHandlers.WeSurvey.postMessage(event)`
2. Android: `WeSurvey.postMessage(JSON.stringify(event))`
3. HarmonyOS: `javaScriptProxy` / `registerJavaScriptProxy` object `WeSurvey`, method `postMessage`. Uses a full-screen `CustomDialog` overlaying a half-sheet or full-screen `Web` view to support landscape right-side sheets and `fullScreen`.
4. `parent.postMessage(event, origin)` (debugging only)

## User Agent

Append `WeSurveySDK/0.1.0` to the WebView User-Agent. The User-Agent carries only the SDK version for server logging and troubleshooting; runtime feature detection uses `window.__WESURVEY_SDK__`.

## Capability Declaration (Reserved)

To let the fill page degrade gracefully across older SDK versions and Tier 3 custom adaptations without an async handshake, hosts MAY inject a read-only object at document start (before page scripts run):

```js
window.__WESURVEY_SDK__ = {
  protocolVersion: 1,
  sdkVersion: "0.1.0",
  capabilities: []
};
```

- **Default when absent**: treat `capabilities` as `[]` (only the four base v1 events: `loaded`, `submitted`, `dismissed`, `failed`).
- **Forward compatibility**: unknown capability strings MUST be ignored by both sides.
- **No extra global functions**: future H5 → Native commands continue to go through `WeSurvey.postMessage(event)`.
- **Reserved extension points** (not yet required in `0.1.0`):
  - `external_nav`: host handles external/deep-link navigation requests instead of unconditionally blocking non-allowlisted URLs.
  - `file_upload`: host bridges `<input type="file">` / camera / permission prompts to the OS.
- Future embedding modes (e.g. inline view) should separate the WebView/bridge **Container** from the modal **Presenter** so both can reuse the same core.

## Machine-Readable Schemas & Conformance Fixtures

- Event schema: [`schema.json`](./schema.json)
- Configuration schema: [`configuration.schema.json`](./configuration.schema.json)
- Error codes schema: [`errors.schema.json`](./errors.schema.json)
- Golden events: `fixtures/events/{loaded,submitted,dismissed,failed}.json`
- Shared test vectors:
  - [`fixtures/url-cases.json`](./fixtures/url-cases.json)
  - [`fixtures/allowlist-cases.json`](./fixtures/allowlist-cases.json)
  - [`fixtures/clamp-cases.json`](./fixtures/clamp-cases.json)
- Interactive bridge fixture: [`fixtures/bridge.html`](./fixtures/bridge.html)
