# WeSurvey Web SDK Example

**English** | [简体中文](./README.zh-CN.md)

Single-screen browser demo for `@wesurvey/web-sdk`'s `embedSystem` and `destroy()`.

## Getting Started

`packages/sdks/web` and `packages/sdks/web/example` are included in the root `pnpm-workspace.yaml`. Install dependencies from the repository root:

```bash
pnpm install

# Optional: build SDK outputs (dev mode aliases directly to ../src)
pnpm --filter @wesurvey/web-sdk run build

# Start the demo (HTTPS with a self-signed cert for local dev)
pnpm --filter wesurvey-web-sdk-example run dev
```

Production build and preview:

```bash
pnpm --filter wesurvey-web-sdk-example run build
pnpm --filter wesurvey-web-sdk-example run preview
```

## Manual Test Steps

1. Paste any iframe-embeddable `https://` URL (such as a survey fill page or system redirect URL) into the input at the top.
2. Click **Embed** (or press Enter): an `iframe` mounts inside the container below.
3. Click **Destroy**: the `iframe` is removed.
4. Enter an empty string, `javascript:alert(1)`, or `file:///etc/passwd` and click **Embed**: a validation error is shown and no `iframe` is mounted.

## Troubleshooting

- **Target page is blank or refuses to connect**: The target site likely sends `X-Frame-Options: DENY` or omits the current origin from its CSP `frame-ancestors` directive.
- **HTTPS certificate warning**: Local `rsbuild dev` uses `@rsbuild/plugin-basic-ssl` with a self-signed certificate; click through in your browser to proceed.
