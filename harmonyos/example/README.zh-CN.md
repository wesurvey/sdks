# WeSurvey HarmonyOS example

[English](./README.md) | **简体中文**

单屏 HarmonyOS Stage 示例工程（API 12+），已通过 `file:../../wesurvey` 依赖 `@wesurvey/app-sdk`，包含 URL 输入、`fullScreen` 开关、Present、Dismiss 与事件日志。

## 启动

1. 安装 [DevEco Studio](https://developer.huawei.com/consumer/cn/deveco-studio/)，在 SDK Manager 确认已安装 **API 12+**（`5.0.0(12)`）及 Phone 模拟器镜像。
2. **Open** 选中 `packages/sdks/harmonyos/example`（不要打开 `wesurvey/`，那是 HAR 库）。
3. 等待右下角 **Sync / ohpm install** 完成，确认 `@wesurvey/app-sdk` 解析成功。
4. 启动 API 12+ 模拟器（或连接真机并按提示登录华为账号签名），点 Run。

## 手测步骤

1. 填入填答页 `https` 链接（形如 `https://<站点>/s2/{sid}/{hash}/`，无需手写 `wesurvey_sdk=1`）。
2. 关闭 `fullScreen` 开关后点 **Present**：竖屏底部约 80% 高度。
3. 半屏时旋转设备：横屏右侧约 50% 宽度。
4. 打开 `fullScreen` 开关后点 **Present**：铺满整屏，右上角关闭按钮应避开状态栏安全区。
5. 提交普通问卷：日志依次输出 `submitted`、关闭窗口、`dismissed`（抽奖/外链结束页不会自动关）。
6. 弹窗未关时再次 **Present**：日志输出 `already_presented`。
7. 输入 `http://example.com` 点 **Present**：日志输出 `unsupported_scheme`。
8. 点 **Dismiss** 或半屏遮罩：日志输出 `dismissed`。

## 常见问题

- **ohpm 找不到 `@wesurvey/app-sdk`**：确认 `entry/oh-package.json5` 指向 `packages/sdks/harmonyos/wesurvey`（含 `oh-package.json5` 和 `Index.ets`）。
- **编译报缺少 `openCustomDialog` / `ComponentContent`**：当前 SDK 低于 API 12，请在 DevEco 中升级到 API 12+。
- **打开目录没有 Run 按钮**：检查是否误开了 `wesurvey/` HAR 目录，应打开 `harmonyos/example`。
- **网页加载失败**：确认模拟器联网正常，且 `entry/src/main/module.json5` 已声明 `ohos.permission.INTERNET`。
- **还原示例**：编坏了执行 `git checkout -- packages/sdks/harmonyos/example`。
