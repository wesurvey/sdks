# WeSurvey Web SDK

[English](./README.md) | **简体中文**

`@wesurvey/web-sdk` 是零依赖的轻量浏览器端 SDK，通过 `<iframe>` 将 WeSurvey 页面嵌入宿主网页。

- **要求**：现代浏览器（支持 `URL`、`iframe`）
- **产物**：ESM、CJS、UMD（`window.wesurveySDK`）与 `.d.ts` 类型声明
- **依赖方式**：当前请用本地 `file:` 依赖；npm / CDN 分发 **Coming soon**
- **相关**：[Example 说明](example/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

宿主 `package.json`：

```json
{
  "dependencies": {
    "@wesurvey/web-sdk": "file:../相对路径/packages/sdks/web"
  }
}
```

先在仓库根目录安装依赖并构建 `dist/`：

```bash
pnpm install
pnpm --filter @wesurvey/web-sdk run build
```

### 方式二：npm / UMD CDN（Coming soon）

```bash
npm install @wesurvey/web-sdk
```

```html
<script src="https://unpkg.com/@wesurvey/web-sdk@0.1.0/dist/umd/index.js"></script>
```

## 快速使用

### ESM / CJS

```ts
import { embedSystem } from '@wesurvey/web-sdk';

const handle = embedSystem({
  url: 'https://example.com/s2/{sid}/{hash}/',
  container: '#survey-container',
  title: '问卷调查',
  onEvent: (event) => {
    // event.type: loaded | submitted | dismissed | failed
    console.log(event.type, event.payload);
  },
});

// 需要时移除 iframe 并清理事件监听
handle.destroy();
```

### UMD

```js
const handle = window.wesurveySDK.embedSystem({
  url: 'https://example.com/s2/{sid}/{hash}/',
  container: '#survey-container',
});
```

## API

### `embedSystem(options)`

仅允许 `http:` / `https:` 链接，自动幂等追加 `wesurvey_sdk=1`，默认设置 `display: block; width: 100%; height: 100%; border: 0` 与 `allow="fullscreen; clipboard-write; camera; microphone; geolocation"`，返回 `{ iframe, destroy }` 操作句柄。

| 参数 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| `url` | `string` | 是 | 要嵌入的 WeSurvey URL（`http:` 或 `https:`） |
| `container` | `HTMLElement \| string` | 是 | 容器元素或传给 `document.querySelector` 的 CSS 选择器 |
| `title` | `string` | 否 | 默认 `<iframe>` 的无障碍 `title`，默认 `'WeSurvey'` |
| `onEvent` | `(event: WeSurveyEvent) => void` | 否 | 监听经 origin / source 校验的问卷事件 |
| `createElement` | `() => HTMLIFrameElement` | 否 | 自定义创建 `<iframe>` 元素 |

## 开发与测试

`packages/sdks/web` 与 `packages/sdks/web/example` 已纳入仓库根目录 `pnpm-workspace.yaml`（原生 SDK 目录与 `react-native/` 仍保持在 workspace 外）：

```bash
pnpm install
pnpm --filter @wesurvey/web-sdk run build   # 构建 ESM、CJS、UMD 产物
pnpm --filter @wesurvey/web-sdk run dev     # 监听模式构建
pnpm --filter @wesurvey/web-sdk run test    # 运行 Vitest 单测
```
