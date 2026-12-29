---
name: arc-sidebar-keys
description: >
  在 arc-replica 维护左侧导航的键盘操作。适用于 ⌘S 切换侧栏时弹出网页保存框或 Web Inspector 的 Console.txt、
  快速连按或长按导致重复切换、侧栏快捷键改键与节流，以及侧栏方向键走行、焦点环和打字搜索争抢焦点。
---

# 侧栏快捷键与键盘走行

项目根目录是本文件所在目录的 `../..`。快捷键和右键怎么认目标，见 [侧栏快捷键与右键复制链接](../arc-replica-development/references/runtime-and-performance.md#侧栏快捷键与右键复制链接)。按键在 [BrowserStore+SidebarKeys.swift](../../source/Sources/ArcReplicaKit/State/BrowserStore+SidebarKeys.swift) 的 `consumeSidebarRowKey`，焦点环在 [SidebarFocus.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarFocus.swift)，行的顺序在 [SidebarList.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarList.swift) 的 `SidebarListRow.rows(in:)`。本文件规定按哪些键、什么时候归侧栏、焦点落在哪一行。

## 切换侧栏的快捷键

- **出现保存框。** 文件名 `Console.txt` 提示 Web Inspector 收到了导出快捷键。沿用应用级本地事件监视器，在 `routeBrowserInput` 中先匹配 ⌘S 和 ⇧⌘S，覆盖主窗口和独立检查器。窗口允许执行命令时，将事件交给 `NSApp.mainMenu.performKeyEquivalent` 解析当前绑定。这两组按键最终都返回 `nil`。即使已改键或解绑，旧组合也不会抵达网页、扩展或检查器。保留 sheet 和模态窗口的命令保护，普通 `s` 继续交给输入框。[事件分发](../../source/Sources/ArcReplicaKit/Application/AppDelegate+Commands.swift)
- **快速连按。** 在 `executeBrowserCommand` 中识别 `.toggleSidebar`，用菜单项当前的键和修饰键调用 `BrowserShortcut.matches`，让节流跟随改键。首按立即执行，后续按键用 `NSEvent.timestamp` 与上次成功切换的时间比较。差值小于 250 ms 就丢弃，满 250 ms 即可再次切换。仅在 `store.perform` 成功后更新时间。这样即使主线程积压了事件，也按实际按键间隔判断。忽略的按键不会延期或在稍后补执行。工具栏点击继续直接执行命令。[菜单命令](../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift)
- **按住不放。** 复用 `BrowserStore.repeatedShortcut` 对 `isARepeat` 的过滤，超过节流间隔的自动连发仍应被忽略。匹配修饰键沿用 `BrowserShortcut.matches`，只比较 ⌘、⇧、⌥、⌃。[快捷键匹配与连发保护](../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift)

### 验证快捷键

从项目根目录运行现有的 `second-space` 场景。它通过 `RuntimeUIRunner.sendKey` 向目标窗口投递带时间戳的按键，可分别断言首按、200 ms 的第二次按下、250 ms 时的系统连发和新的按下。网页输入框既要收到普通字母，也要确认页面监听器没有收到保存组合。[工作区回归夹具](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

```sh
/usr/bin/arch -arm64 make build
ARC_REPLICA_UI_REPORT_DIR="$(mktemp -d)" /usr/bin/arch -arm64 python3 tools/validate.py --workspace --scenario second-space --foreground
```

场景会按实际布局检查停靠或独立窗口。要单独覆盖独立检查器，复用 `FixtureServer` 和 `run_app_check` 启动同一场景，把 `-__WebInspectorPageGroupLevel1__.WebKit2InspectorStartsAttached NO` 作为本次测试应用的启动参数。核对报告里的 `The detached inspector owns the key window` 和侧栏恢复且未弹出保存框的断言。

## 方向键什么时候归侧栏

沿用打字搜索的那条规则：点过侧栏（`sidebarKeyboard`），并且没有网页或输入框占着键盘。网页占着键盘时方向键留给网页滚动。不要改成「点过侧栏就抢方向键」，否则点一下标签再按 ↓ 滚动页面会变成移动侧栏。

没有搜索词时，`consumeTypeTravel` 先把按键交给 `consumeSidebarRowKey`。带 ⌘、⌥ 或 control 的组合都不接。

## 按键

| 键 | 焦点在标签上 | 焦点在文件夹上 |
| --- | --- | --- |
| ↑ ↓ | 移到上一行或下一行，到头就停住 | 同左 |
| ← | 移到上一级的文件夹；顶层没有上一级时不动 | 开着就折叠；已经折叠就移到上一级的文件夹 |
| → | 不动 | 折叠就展开；开着就移到里面的第一行 |
| 回车 | 打开这个标签 | 折叠或展开 |
| 空格 | 显示预览缩略图，再按一次收起 | 折叠或展开 |
| ⌫ 或 ⌦ | 关闭：Today 标签归档，固定标签挂起后留在侧栏 | 不动 |
| Esc | 放下焦点环 | 同左 |

- 还没有焦点时按 ↓ 或 ↑，焦点落在当前标签那一行；没有选中标签时，↓ 落在第一行，↑ 落在最后一行。
- 分屏组的那一行可以走到，回车打开这一组。已保留项目的行跳过。
- 空格用的是悬停预览的同一个缩略图（`toggleSidebarPreview`），前提也一样：这一页已经显示在窗口里，或者别的面板正占着窗口时，不会弹出预览。
- 打一个字母会开始打字搜索，同时放下焦点环，高亮交给搜索结果。
- 不在这些键里，或者当前行没有可做的动作，按键交还给网页。

## 走的是同一份行

`SidebarListRow.rows(in:)` 同时供列表和走行使用，开着「已标记」时两边看到的是同一批行。不要为键盘另写一份行序。

## 打开之后键盘留在侧栏

`focusMountedPage` 在焦点环停着时不把键盘交给网页，所以回车打开一个标签之后还能接着按方向键。在侧栏里点一下会放下焦点环，网页照旧拿走键盘。

## 焦点环

`SidebarFocusRing` 画一圈 2pt 的强调色描边，贴着标签行、文件夹行和分屏组行的底。它不是悬停的淡底，也不是选中的浅槽。不接收点击，也不进辅助功能树。

焦点存在 `BrowserStore.sidebarFocus` 里，只有行在观察它：移动焦点只重画两行，窗口的其余部分不跟着重画。不要把它并进会让整个工作区重画的那批已发布属性。

## 验证方向键走行

只调整走行或焦点环且用户未要求查看窗口时，沿用源码交付。需要实机验收时走以下步骤。

1. 改了应用源码先构建应用，再跑 `make window-ui-checks`，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。
2. `checkSidebarKeys` 把按键经 `NSApp.postEvent` 投进窗口，窗口号写对了侧栏的监听器才收得到。刚选中的页面要等挂载结束才拿走键盘，所以先等一下，再 `window.makeFirstResponder(nil)`。见 [往窗口里投按键](../arc-agent-checks/SKILL.md#往窗口里投按键)。
3. 检查名：`Down rests the ring on the selected tab and Up moves it to the row above`、`Left on a tab inside a folder moves the ring to that folder`、`Left folds a rested folder and Right unfolds it`、`Right on an open folder moves the ring to its first row`、`Return opens the rested tab`、`Space previews the rested tab without switching to it and Space again hides it`、`Delete suspends a rested pinned tab and keeps it in the sidebar`、`Delete archives a rested Today tab`、`Esc drops the ring, and a typed letter drops it and starts Type Travel instead`。
4. 焦点环的样子没有检查断言，只能看窗口确认。

## 何时停

用户说不要编译或不要打包时，改完按键和焦点环就停，不运行 `make debug`、`make runtime-checks`，也不安装。没在窗口里按过就不要说方向键已经能用。
