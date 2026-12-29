---
name: arc-settings-feedback
description: >
  在 arc-replica 给设置里的一处改动加反馈：改完之后能撤回，或者让人看出它作用在哪个范围。
  用户说改了设置没有任何提示、改错了退不回去、撤销把别的设置也一起回滚了、
  撤销提示不消失或者叠了好几条、看不出一项设置是对所有 Space 还是只对当前 Space 或当前 Profile 生效、
  想在控件旁边标作用范围、章节标题没说清范围时使用。
  只扩展现有的撤销条和作用范围标签，不做多步历史，不改设置背后的规则。
  章节怎么排、目录和搜索见 arc-settings-outline。用户没要求看到窗口时不要编译或打包。
---

# 设置改动的反馈：撤销与作用范围

项目根目录是本文件所在目录的 `../..`。设置怎么分章节、怎么搜，见 [设置章节与目录](../arc-settings-outline/SKILL.md)。改的到底是什么（Profile、归档时间、云同步）各见 [Arc Replica 开发](../arc-replica-development/SKILL.md) 的任务索引。本文件只规定改完设置之后窗口里发生什么：怎么撤回，怎么看出作用在哪。

## 撤销只有一步

- 机制在 [BrowserStore+SettingsUndo.swift](../../source/Sources/ArcReplicaKit/State/BrowserStore+SettingsUndo.swift)：`offerSettingsUndo` 记下一句话和一个还原闭包，`undoSettingsChange` 执行还原，`dismissSettingsUndo` 收起。
- `SettingsUndoBar` 贴在设置表单的底部，是 `SettingsView.settingsForm` 上的 overlay。整条栏的 identifier 是 `settings.undo`，撤销按钮的无障碍标签是「撤销设置修改」，关闭按钮是「关闭撤销提示」。
- 只保留最近一步，没有历史：新的改动替换旧的，8 秒后自动消失。撤销、关闭之后栏都消失。
- 还原闭包只拿到 `BrowserState`。按 id 找回对象，不要按数组下标：撤销的时候用户可能已经切到了别的 Space，列表也可能变了。
- 只还原那一处改动。快捷键存在两处，绑定文档和 Arc 导入里留的那份，用 `BrowserState.restoreShortcutOverrides(bindings:importedDocument:)` 只还原这两处。把整份 `arcImport` 导回去，会连这 8 秒里别的导入元数据一起回滚。
- 撤销之后调一次 `onCommandsChanged?()`：被撤销的可能是一个快捷键，菜单要跟着更新。

## 现在哪里接了撤销

| 改动 | 在哪里记下旧值 | 还原什么 |
|---|---|---|
| Space 配色，预设和手输的背景色 | `BrowserStore.setSpaceBackground` | 那个 Space 的颜色和主题，按 Space 的 id 找 |
| 快捷键 | `BrowserStore.setShortcut` | 绑定文档和导入里的那一份 |
| 链接分流规则的添加和删除 | `SettingsView` 里改 `routingRules` 的两个按钮 | 改动之前的整份规则列表 |

加一处新的：在改动**之前**记下旧值，`store.change` 返回成功**之后**才调用 `offerSettingsUndo`。失败的改动不提供撤销。

## 作用范围

- 章节的作用范围写在 `SettingsCategory.scope`，章节标题和目录行都读它。
- 章节标题悬停时说明范围（`SettingsCategoryHeading.hint`）。Profile 类的章节列出这个 Profile 用于哪些 Space，从当前 Space 的 Profile 推出来（`profileSpaces`）；其余的写「对所有 Space 生效」「只影响当前的 Space」或「只影响当前网站」。无障碍读的是同一段。
- 控件只在作用范围**比所在章节更窄**时才带标签（`SettingsScopeChip`），和章节一样的不重复标，标题已经说了。标签的无障碍名字是「作用范围：<简称>」。
- 目前只有一处：「实时文件夹」的规则绑定在所选的文件夹上，属于当前 Space，而它所在的「标签页」一章写的是对所有 Space 生效。
- 加标签之前先核实控件真正的范围。「标签页」和「链接分流」两章核实过：常驻网站、标签样式和分流规则都是全局的，和章节一致，所以没有标。标错比不标更糟。

## 验收

1. 改了应用源码先构建应用，再跑 `make window-ui-checks`，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。`swift build` 不会更新检查用的那个应用包。
2. 撤销和作用范围的检查是 `RuntimeUIRunner.checkSettingsFeedback`，在打开设置的检查里运行：`Changing the Space color offers undo, which puts the color back and clears the bar`、`Changing a shortcut offers undo, which restores the key bindings`、`Adding a routing rule offers undo, which takes the rule back`、`Resting on a chapter heading says where its settings reach, and which Spaces use the Profile`、`The live-folder rule carries the narrower scope it really has`。
3. 分组表单里的开关和带标题的输入框不一定把文字暴露成标签，检查要按 identifier 找；SwiftUI 的 `accessibilityHint` 读回来是 `accessibilityHelp`。两条都见 [Agent 验收](../arc-agent-checks/SKILL.md#设置表单里的控件怎么找)。
4. 提示条的样子和悬停提示的观感没有检查断言，只能看窗口确认。

## 何时停

用户说不要编译或不要打包时，改完撤销和作用范围就停，不运行 `make debug`、`make runtime-checks`，也不安装。没看过窗口就不要说改完设置有反馈。
