# WeSurvey Web SDK example

[English](./README.md) | **简体中文**

单屏浏览器示例页面，用于演示 `@wesurvey/web-sdk` 的 `embedSystem` 与 `destroy()`。

## 启动

`packages/sdks/web` 与 `packages/sdks/web/example` 已纳入仓库根目录 `pnpm-workspace.yaml`，在仓库根目录安装依赖即可：

```bash
pnpm install

# 可选：构建 SDK 产物（dev 模式会通过 alias 直接读 ../src）
pnpm --filter @wesurvey/web-sdk run build

# 启动示例（默认 HTTPS，自签证书仅用于本地开发）
pnpm --filter wesurvey-web-sdk-example run dev
```

生产构建与预览：

```bash
pnpm --filter wesurvey-web-sdk-example run build
pnpm --filter wesurvey-web-sdk-example run preview
```

## 手测步骤

1. 在顶部输入框粘贴任意可被 `iframe` 嵌入的 `https://` 链接（例如问卷填答页或系统跳转链接）。
2. 点击 **Embed**（或按回车）：页面下方容器挂载 `iframe`。
3. 点击 **Destroy**：移除 `iframe`。
4. 输入空字符串、`javascript:alert(1)` 或 `file:///etc/passwd` 后点击 **Embed**：页面提示校验错误，不挂载 `iframe`。

## 常见问题

- **目标页面空白或报拒绝连接**：目标站点若返回了 `X-Frame-Options: DENY` 或未在 CSP `frame-ancestors` 中放行当前源，浏览器会阻止嵌入。
- **HTTPS 证书提示**：本地 `rsbuild dev` 启用了 `@rsbuild/plugin-basic-ssl` 自签证书，浏览器点击继续访问即可。
