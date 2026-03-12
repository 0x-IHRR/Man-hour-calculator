# ManHourTracker

一个原生的 macOS 菜单栏工时记录 MVP。

## 已实现能力

- 菜单栏常驻，无 Dock 图标
- 开始工作 / 结束工作
- 支持一天多段会话
- 本地事件流存储，数据写入 `Application Support/ManHourTracker/events.jsonl`
- 本周总时长 + 每日明细汇总
- 全局快捷键切换开始/结束
- 系统休眠、锁屏、关机、应用退出时自动结束
- 启动时自动补齐上次未正常结束的会话
- 开机自启设置

## 本地开发

```bash
swift run
```

首次拉取依赖后会直接启动菜单栏应用。

## 构建 `.app`

```bash
chmod +x "./scripts/build_app.sh"
"./scripts/build_app.sh"
```

输出目录：

```text
./dist/ManHourTracker.app
```

## 打开方式

- 直接用 Xcode 打开 [Package.swift](/Users/ihrr/Code/python/MVP/Man-hour calculator/Package.swift)
- 或者使用 `swift run`

## 快捷键

- 默认：`Option + Shift + Command + W`
- 可在应用设置里修改主按键与修饰键
