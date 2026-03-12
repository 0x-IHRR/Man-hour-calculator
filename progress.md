# 进度日志

## 2026-03-12
- 建立任务规划文件
- 确认当前入口使用 `MenuBarExtra`
- 确认目标方案为 `NSStatusItem + NSPopover + SwiftUI Hosting`
- 完成入口替换：左击图标直接切换计时，右击图标显示面板
- 将设置入口改为显式回调，避免脱离 SwiftUI 场景树后环境值失效
- `swift build` 通过
- `swift test` 通过（7 个测试）
- 重新打包并启动新版应用进程
- 为状态栏左击增加 160ms 的轻量瞬时反馈
- 设置页增加当前应用路径、安装到 `~/Applications`、打开系统设置批准的操作入口
- 开机自启开关在应用不位于 `Applications` 目录时禁用，避免误导性失败
