---
name: arc-feature-gaps
description: 在 Arc Replica 审查功能迁移提交、判断剩余开发任务或修复已接入功能的回归时使用。对照功能清单和真实调用链，定位私密窗口、Profile 数据清理、配置重新继承、媒体、命令栏、画布与截图可复用的实现和验收入口。
---

# 原版功能缺口迁移

项目根目录是本文件所在目录的 `../..`。先读 [功能缺口清单](../../docs/ARC-FEATURE-GAPS.md)，再对照工作树源码，不要只信清单里的“已迁移”标记。清单在 `docs/`，不在 `analysis/`。

## 完成度怎么判

- 原版有对应 Swift 类型、源码路径或用户文案，只说明原版有这项能力。
- 模型里已有字段（例如 `BrowserTab.muted`）不等于运行时已生效。
- 只有命令、界面和真实行为都接上，才算迁完。迁完后更新清单对应行，不要另写第二份缺口表。
- 类型数、字符串条数随样本变化，从 `analysis/swift-types.json` 和当前二进制读取，不写成永久常量。
- 源码、技能和夹具不收录真实 URL、标题、Cookie、密码或网站存储正文。

## 当前边界

清单记录功能范围。审查一批提交或排修复顺序时，沿用户入口追到实际读写数据的位置。优先处理普通会话留下私密记录、重新继承后本地内容消失，以及界面提示成功但操作只完成一部分的情况。按改动选用[迁移回归审查](references/regression-review.md)中的调用链和夹具。

仍不要做：Reader Mode、日历/Outlook 预览、CloudKit 侧栏同步、系统画中画、全磁盘导入。逐标签音量、本地画布、页内问答、局部截图、Today「整理」、航班搜索和图片搜索已经有入口。音量不调用 `_setMediaVolumeForTesting:`，画布不读云端正文，问答不发明页面里没有的句子，航班不订票。入口见 [迁移约定](references/migration.md)。

## 扩展时遵守

1. 新用户入口注册进 `BrowserCommandID`，需要设置时按 [设置章节与目录](../arc-settings-outline/SKILL.md) 把 Section 放进对应的章节（先定作用范围是全局、当前 Space、当前 Profile 还是当前网站），需要内部地址时扩展 `ArcInternalPage`。不要另起一套菜单或命令表，也不要把设置做成独立窗口。
2. Core 不依赖 AppKit、SwiftUI 或 WebKit。规则、搜索引擎、主题和快捷键覆盖放 Core；WebKit 调用留在 Kit。
3. 云能力本地降级。笔记保持文本。本地画布、播放条、原文摘录和航班搜索都不是云端 Easel、画中画、Arc Max 或订票。翻译只走系统框架，并按 [迁移约定](references/migration.md) 的系统版本门控。
4. 按 Profile 隔离规则集、网站数据和历史。私密窗口不写入普通历史，也不复用持久 `WKWebsiteDataStore`。
5. 验收用合成夹具或临时会话，沿用 `RuntimeUIRunner` 里的本地页面，不要另起一套检查进程。怎么加场景、identifier 和失败探针见 [Agent 验收](../arc-agent-checks/SKILL.md)。命令栏 Tab 由 `SiteSearchTabCatcher` 接住；字段编辑器会先把 Tab 当成移动焦点，不要只靠 SwiftUI 的 `onKeyPress`。命令栏历史候选用夹具历史，不用个人浏览记录。

设置保存后，若需要确认当前窗口何时生效，按[快捷键与 Space 配色验收](references/regression-review.md#设置页的快捷键与-space-配色)检查菜单派发和工作区像素。实现入口与系统接口见[迁移约定](references/migration.md)。
