# WeSurvey iOS SDK

[English](./README.md) | **简体中文**

通过 `WeSurvey.present` 在 iOS App 内以半屏（竖屏底部 80%、横屏右侧 50%）或全屏方式打开填答页。

- **要求**：iOS 13+，Swift 5.7（支持 Objective-C）
- **约束**：仅加载 `https`；须在主线程传入 `UIViewController`；Cookie 使用非持久 `WKWebsiteDataStore`
- **相关**：[协议](../protocol/README.zh-CN.md) · [测试与场景表](../TESTING.md) · [Example 说明](Examples/Host/README.zh-CN.md)

## 安装

### 方式一：本地引入（当前可用）

Xcode 打开宿主工程 → **File → Add Package Dependencies…** → **Add Local…**，选中 `packages/sdks/ios`（含 `Package.swift`），勾选 **WeSurvey** 加入 App target。

或直接写入 `Package.swift`：

```swift
dependencies: [
    .package(path: "相对或绝对路径/packages/sdks/ios"),
]
// target dependencies 中添加 "WeSurvey"
```

### 方式二：中心化仓库安装（Coming soon）

- **Swift Package Manager**（即将上线）：

  ```swift
  dependencies: [
      .package(url: "https://github.com/wesurvey/wesurvey-ios-sdk.git", from: "0.1.0"),
  ]
  ```

- **CocoaPods**（即将上线，主要用于 Flutter / RN 等桥接）：

  ```ruby
  pod 'WeSurvey', '~> 0.1.0'
  ```

## 快速使用

### Swift

```swift
import WeSurvey

let config = WeSurveyConfiguration()
config.presentationMode = .halfSheet // 或 .fullScreen

do {
    let session = try WeSurvey.present(
        from: self, // UIViewController，主线程调用
        url: URL(string: "https://example.com/s2/{sid}/{hash}/")!,
        configuration: config
    ) { event in
        switch event.type {
        case "loaded": break
        case "submitted": print(event.answerHash ?? "", event.autoClose)
        case "dismissed": print(event.reason ?? "") // user | submitted | host | error
        case "failed": print(event.errorCode ?? "")
        default: break
        }
    }
    // 需要时主动关闭：session.dismiss()
} catch let error as WeSurveyError {
    print(error.code) // invalid_url / unsupported_scheme / already_presented / ...
}
```

SwiftUI 请通过 `UIViewControllerRepresentable` 或当前顶层 `UIViewController` 调用。

### Objective-C

```objc
WeSurveyConfiguration *config = [WeSurveyConfiguration new];
config.presentationMode = WeSurveyPresentationModeFullScreen;
NSError *error = nil;
WeSurveySession *session = [WeSurvey presentFrom:self
                                            url:[NSURL URLWithString:@"https://example.com/s2/{sid}/{hash}/"]
                                  configuration:config
                                        onEvent:^(WeSurveyEvent *event) {
                                            NSLog(@"%@ %@", event.type, event.payload);
                                        }
                                          error:&error];
if (error) {
    NSLog(@"%@", error.userInfo[@"code"]);
}
```

## 配置项（`WeSurveyConfiguration`）

| 属性 | 默认值 | 说明 |
| --- | --- | --- |
| `presentationMode` | `.halfSheet` | `.halfSheet` / `.fullScreen` |
| `portraitHeightFraction` | `0.8` | 竖屏半屏高度比例，夹紧到 `0.4...0.8` |
| `landscapeWidthFraction` | `0.5` | 横屏半屏宽度比例，夹紧到 `0.5...0.8` |
| `dismissOnSubmit` | `true` | 交卷后是否自动关闭 |
| `dismissOnBackdrop` | `true` | 半屏点击遮罩是否关闭 |
| `extraAllowedHosts` | `[]` | 额外允许加载的域名 |

SDK 会幂等追加 `wesurvey_sdk=1`。同步校验失败抛 `WeSurveyError`（`code` 为 snake_case）；网页加载失败走 `failed` 事件。

## 权限与能力说明

基础题型、附件/相册选择与视频播放无需额外代码配置。仅当你的问卷用到以下能力时，才需要在宿主 `Info.plist` 中添加对应用途说明字段：

| 问卷能力 | `Info.plist` 字段 |
| --- | --- |
| 定位题（GPS） | `NSLocationWhenInUseUsageDescription` |
| 拍照 / 摄像 | `NSCameraUsageDescription` |
| 录音 / 录像 | `NSMicrophoneUsageDescription` |
| 相册上传 | `NSPhotoLibraryUsageDescription` |

## 运行 Example 与单测

```bash
# 打开 UIKit 示例工程（已本地链好 WeSurvey）
open packages/sdks/ios/Examples/Host/WeSurveyExample.xcodeproj

# 运行 SDK 单测（模拟器名称以 xcrun simctl list devices available 为准）
cd packages/sdks/ios
xcodebuild test -scheme WeSurvey -destination 'platform=iOS Simulator,name=iPhone 17'
```

> 若 Xcode 提示 `Missing package product 'WeSurvey'`，通常是有另一个打开的 Xcode 窗口也引用了同一份 `packages/sdks/ios` 本地包。关掉另一个窗口后执行 **File → Packages → Reset Package Caches**（或重启 Xcode）即可。
