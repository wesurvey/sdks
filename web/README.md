# WeSurvey Web SDK

**English** | [简体中文](./README.zh-CN.md)

`@wesurvey/web-sdk` is a zero-dependency lightweight browser SDK that embeds WeSurvey pages into a host web page via `<iframe>`.

- **Requirements**: Modern browsers (with `URL` and `iframe` support)
- **Formats**: ESM, CJS, UMD (`window.wesurveySDK`), and `.d.ts` type declarations
- **Distribution**: Use a local `file:` dependency for now; npm / CDN distribution is **Coming soon**
- **Related**: [Example](example/README.md)

## Installation

### Option 1: Local dependency (available now)

Host `package.json`:

```json
{
  "dependencies": {
    "@wesurvey/web-sdk": "file:../path/to/packages/sdks/web"
  }
}
```

Install dependencies and build `dist/` from the repository root first:

```bash
pnpm install
pnpm --filter @wesurvey/web-sdk run build
```

### Option 2: npm / UMD CDN (Coming soon)

```bash
npm install @wesurvey/web-sdk
```

```html
<script src="https://unpkg.com/@wesurvey/web-sdk@0.1.0/dist/umd/index.js"></script>
```

## Quick Start

### ESM / CJS

```ts
import { embedSystem } from '@wesurvey/web-sdk';

const handle = embedSystem({
  url: 'https://example.com/s2/{sid}/{hash}/',
  container: '#survey-container',
  title: 'Survey',
  onEvent: (event) => {
    // event.type: loaded | submitted | dismissed | failed
    console.log(event.type, event.payload);
  },
});

// Remove the iframe and event listener when done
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

Allows `http:` and `https:` URLs only, idempotently appends `wesurvey_sdk=1`, defaults the iframe to `display: block; width: 100%; height: 100%; border: 0` with `allow="fullscreen; clipboard-write; camera; microphone; geolocation"`, and returns an `{ iframe, destroy }` handle.

| Option | Type | Required | Description |
| --- | --- | --- | --- |
| `url` | `string` | Yes | WeSurvey URL to embed (`http:` or `https:`) |
| `container` | `HTMLElement \| string` | Yes | Container element or CSS selector passed to `document.querySelector` |
| `title` | `string` | No | Accessible `title` for the default `<iframe>` (defaults to `'WeSurvey'`) |
| `onEvent` | `(event: WeSurveyEvent) => void` | No | Callback receiving origin/source-verified WeSurvey events |
| `createElement` | `() => HTMLIFrameElement` | No | Custom factory for creating the `<iframe>` element |

## Development & Testing

`packages/sdks/web` and `packages/sdks/web/example` are included in the root `pnpm-workspace.yaml` (native SDK directories and `react-native/` stay outside the workspace):

```bash
pnpm install
pnpm --filter @wesurvey/web-sdk run build   # Build ESM, CJS, and UMD outputs
pnpm --filter @wesurvey/web-sdk run dev     # Watch mode build
pnpm --filter @wesurvey/web-sdk run test    # Run Vitest unit tests
```
