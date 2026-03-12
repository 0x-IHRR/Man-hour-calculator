# 发现记录

- 当前菜单栏入口位于 [ManHourTrackerApp.swift](/Users/ihrr/Code/python/MVP/Man-hour%20calculator/Sources/ManHourTracker/App/ManHourTrackerApp.swift)，使用 `MenuBarExtra(.window)`。
- `MenuBarExtra` 不适合稳定区分左击直接动作与右击弹出面板，因此需要切到 `AppKit` 的 `NSStatusItem`。
- 现有业务层已经独立：`AppModel`、`SessionController`、`ReportService`、`HotkeyService` 都可以直接复用。
- 面板主体已经封装在 [MenuBarRootView.swift](/Users/ihrr/Code/python/MVP/Man-hour%20calculator/Sources/ManHourTracker/UI/MenuBarRootView.swift)，适合直接放进 `NSPopover`。
- `MenuBarRootView` 原先依赖 `openSettings` 环境值；切到 `NSHostingController` 后，需要显式传入打开设置窗口的回调。
- `NSHostingController.sizingOptions = [.preferredContentSize]` 在当前 Xcode/SDK 可用，能够让 `NSPopover` 跟随 SwiftUI 内容尺寸变化。
- 对于 `SMAppService.mainApp`，光有 API 调用还不够；从非 `Applications` 目录运行时，实际体验会退化成 `notFound` 或不可用，因此设置页需要直接暴露安装到 `~/Applications` 的路径。
- 开机自启在 `requiresApproval` 状态下，直接提供跳转系统设置的入口，比只显示文字提示更可用。
