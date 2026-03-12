# 任务计划

## 目标
- 将菜单栏入口从 `MenuBarExtra` 替换为 `NSStatusItem`
- 实现左击图标直接开始/结束计时
- 实现右击图标弹出当前详情面板
- 保留现有状态机、存储、汇总、设置与快捷键逻辑
- 给状态栏左击补一个轻量瞬时反馈
- 让开机自启具备可落地的安装与批准路径

## 阶段
- [completed] 读取当前入口与菜单栏实现，确认最小改动路径
- [completed] 实现 `NSStatusItem` 控制器与左右键分流
- [completed] 接入现有 SwiftUI 面板与设置页
- [completed] 编译、测试、打包、启动验证
- [completed] 补充状态栏轻量反馈与开机自启安装/批准流程

## 关键决策
- 不引入暂停状态，沿用现有多段会话模型
- 面板继续用现有 SwiftUI 视图，通过 `NSPopover` 承载
- 图标状态继续复用当前的“计时中/空闲”视觉语义

## 错误记录
- `planning-with-files` 的 `session-catchup.py` 在当前机器不存在，改为直接建立规划文件并继续
