# WeSurvey iOS Example

[English](./README.md) | **简体中文**

单屏 UIKit 示例工程（已本地 SPM 链接 `packages/sdks/ios` 的 `WeSurvey`），包含 URL 输入、`fullScreen` 开关、Present、Dismiss 与事件日志。

## 启动

1. 安装 [Xcode](https://developer.apple.com/xcode/)，首次打开同意许可并安装 iOS Simulator runtime。
2. 打开工程：

   ```bash
   open packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj
   ```

3. 顶部选择一台 **iPhone 模拟器**（如 iPhone 17），按 `⌘R` 运行（真机需配置自己的签名团队）。

命令行构建与单测（模拟器名以 `xcrun simctl list devices available` 为准）：

```bash
# 构建 Example
cd packages/sdks/ios/Examples/Host
xcodebuild -scheme WeSurveyExample -destination 'platform=iOS Simulator,name=iPhone 17' build

# 运行 SDK 单测
cd packages/sdks/ios
xcodebuild test -scheme WeSurvey -destination 'platform=iOS Simulator,name=iPhone 17'
```

## 手测步骤

1. 填入填答页 `https` 链接（形如 `https://<站点>/s2/{sid}/{hash}/`，无需手写 `wesurvey_sdk=1`）。
2. 关闭 `fullScreen` 后点 **Present**：竖屏底部约 80% 高度。
3. 半屏时按 `⌘←` / `⌘→` 旋转：横屏右侧约 50% 宽度。
4. 打开 `fullScreen` 后点 **Present**：铺满整屏。
5. 提交普通问卷：日志依次输出 `submitted`、关闭窗口、`dismissed`（抽奖/外链结束页不会自动关）。
6. 弹窗未关时再次 **Present**：日志输出 `already_presented`。
7. 输入 `http://example.com` 点 **Present**：日志输出 `unsupported_scheme`。
8. 点 **Dismiss** 或半屏遮罩：日志输出 `dismissed`。

## 常见问题

- **`Missing package product 'WeSurvey'`**：同一本地 Swift Package 目录不能同时被两个打开的 Xcode 窗口占用。若其他 Xcode 窗口也引用了 `packages/sdks/ios`（如集成调试工程），先关闭另一个窗口，再执行 **File → Packages → Reset Package Caches**（或 `⌘Q` 重启 Xcode）。
- **Package 解析失败**：确认 `packages/sdks/ios/Package.swift` 存在，不要单独拷走 `Examples/Host/`。
- **还原示例**：本目录是完整提交工程，编坏了执行 `git checkout -- packages/sdks/ios/Examples/Host`。
