# 发现记录

- 当前菜单栏入口位于 [ManHourTrackerApp.swift](/Users/ihrr/Code/python/MVP/Man-hour%20calculator/Sources/ManHourTracker/App/ManHourTrackerApp.swift)，使用 `MenuBarExtra(.window)`。
- `MenuBarExtra` 不适合稳定区分左击直接动作与右击弹出面板，因此需要切到 `AppKit` 的 `NSStatusItem`。
- 现有业务层已经独立：`AppModel`、`SessionController`、`ReportService`、`HotkeyService` 都可以直接复用。
- 面板主体已经封装在 [MenuBarRootView.swift](/Users/ihrr/Code/python/MVP/Man-hour%20calculator/Sources/ManHourTracker/UI/MenuBarRootView.swift)，适合直接放进 `NSPopover`。
- `MenuBarRootView` 原先依赖 `openSettings` 环境值；切到 `NSHostingController` 后，需要显式传入打开设置窗口的回调。
- `NSHostingController.sizingOptions = [.preferredContentSize]` 在当前 Xcode/SDK 可用，能够让 `NSPopover` 跟随 SwiftUI 内容尺寸变化。
