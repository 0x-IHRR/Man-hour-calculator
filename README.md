# ManHourTracker

一个原生的 macOS 菜单栏工时记录工具。

它的目标很简单：尽量少打扰，只记录你每天什么时候开始干活、什么时候结束，并给出本周汇总。

## 功能

- 菜单栏常驻，无 Dock 图标
- 左击菜单栏图标直接开始 / 结束记录
- 右击菜单栏图标打开详情面板
- 支持一天多段会话
- 本周总时长与每日明细汇总
- 全局快捷键切换开始 / 结束
- 系统休眠、锁屏、关机、应用退出时自动结束
- 启动时自动补齐上次未正常结束的会话
- 开机自启设置
- 本地持久化存储，不依赖云端服务

## 系统要求

- macOS 14 或更高版本

## 下载与安装

### 从 GitHub Releases 下载

发布页面：

- [Releases](https://github.com/0x-IHRR/Man-hour-calculator/releases)

下载最新的：

- `ManHourTracker-<version>-macos.zip`

### 安装步骤

1. 下载并解压 `zip`
2. 将 `ManHourTracker.app` 拖到“应用程序”
3. 双击打开应用

应用启动后不会出现在 Dock 中，而是出现在右上角菜单栏。

## 首次打开如果被 macOS 拦截

因为当前发布版本是 GitHub 直接分发的 `.app`，不是通过 App Store 发布，首次打开时 macOS 可能会提示无法验证开发者。

可以用下面任一方式放行：

1. 在 Finder 中找到 `ManHourTracker.app`
2. 右键应用，选择“打开”
3. 在系统弹窗里再次点“打开”

如果还是被拦截：

1. 打开“系统设置”
2. 进入“隐私与安全性”
3. 在底部找到被拦截的应用提示
4. 点击“仍要打开”

## 使用方式

### 菜单栏交互

- 左击图标：开始记录；再次左击：结束当前这段记录
- 右击图标：打开详情面板

图标状态：

- 空心圆：当前未在记录
- 实心圆：当前正在记录

### 详情面板

右击图标后可以看到：

- 当前状态
- 当前会话时长
- 本周总时长
- 每日汇总明细
- 撤销上一步
- 设置入口

### 快捷键

- 默认快捷键：`Option + Shift + Command + W`
- 可在设置中修改主按键和修饰键

### 开机自启

在设置里可以开启“登录时自动启动”。

如果当前应用不在“应用程序”目录中，设置页会提示先安装到“应用程序”并重新打开。  
这是 macOS 登录项机制的要求，不是应用本身的限制。

## 数据存储

当前版本使用本地事件流文件存储，不使用数据库。

默认路径：

```text
~/Library/Application Support/ManHourTracker/events.jsonl
```

每一行是一条事件记录，例如：

- `start`
- `end`
- `auto_end`

应用会基于这些事件推导出完整的工作会话和周汇总。

## 本地开发

### 直接运行

```bash
swift run
```

### 运行测试

```bash
swift test
```

### 构建 `.app`

```bash
chmod +x "./scripts/build_app.sh"
"./scripts/build_app.sh" release
```

输出目录：

```text
./dist/ManHourTracker.app
```

### 打包发布 zip

```bash
ditto -c -k --sequesterRsrc --keepParent \
  "dist/ManHourTracker.app" \
  "dist/ManHourTracker-0.1.0-macos.zip"
```

## 用 Xcode 打开

- 直接用 Xcode 打开 [Package.swift](/Users/ihrr/Code/python/MVP/Man-hour%20calculator/Package.swift)

## 当前版本说明

这是一个 MVP 版本，当前优先保证：

- 记录稳定
- 交互足够轻
- 本地可用

还没有做的内容包括：

- 云同步
- 数据导出
- 完整历史编辑
- App Store 发布
- 正式 Developer ID 签名与 notarization
