---
name: arc-space-hover
description: >
  在 arc-replica 调整左下角 Space 图标的切换。
  用户说要点一下才切换、鼠标停下就要切换、扫过图标连着切、拖拽或菜单开着也切了、
  悬浮后图标滑走又切到旁边、悬停卡片盖住新 Space 时使用。
  只扩展现有的一次等待和同一个 switchSpace。不给资料库或加号加悬浮动作，
  标签行和收藏格沿用各自的选择行为，不在等待期间新开网页。
  用户没要求看到窗口时不要编译或打包。
---

# 左下角 Space 悬浮切换

项目根目录是本文件所在目录的 `../..`。底栏左右按钮、行星和圆点怎么画，见 [侧栏底部布局](../arc-replica-development/references/structure-and-assets.md#侧栏底部布局)。切 Space 慢不慢，见 [Space 切换与命令栏延迟](../arc-replica-development/references/runtime-and-performance.md#space-切换与命令栏延迟)。本文件只规定指针怎样切换 Space。

## 只扩展现有的一次等待

每个 Space 图标都走 [SpaceIconButton](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarFooter.swift) → `scheduleSpaceHoverSwitch` → `switchSpace`。行星、音符、火箭、圆点和自定义图标是同一条路径，不要按图标各写一份。

- 等待只写在 `scheduleSpaceHoverSwitch` 里的那一次 `Task.sleep`，现在是 200ms。不要再加一个定时器。未满就离开，或只是扫过，就取消上一次等待。
- 点击仍是按钮动作，马上 `switchSpace`。已经是当前 Space 时不要再切一次。
- 左端「归档与历史」和右端加号不调用 `scheduleSpaceHoverSwitch`。悬浮不要打开资料库，也不要新建 Space。
- 命令栏里的「切换 Space」和菜单里的 `selectSpace` 仍是确认后才切。不要改成悬浮就提交。
- 普通标签行悬停只预览，已标记行由 `scheduleTaggedHoverSelect` 处理停留选中；设置里关掉「打了标记的标签悬浮时自动切换」后，已标记行也只预览。收藏格点击和标签选中后的宽度变化见[侧边栏悬停与选中后收窄](../arc-sidebar-width/SKILL.md)。

## 指针必须是停着的

`pointerCanRestToActivate` 是唯一条件。Space 悬浮和 `scheduleSidebarPreview` 都调用它。不要在按钮上再写一套「如果菜单开着」。

必须同时是：应用在前台、有 key 窗口且没有附着的确认框、没有模态窗口、没有鼠标按键、没有正在跟踪的菜单、Type Travel 没有查询，并且没有挡住浏览的面板。命令栏、资料库、Peek、换图标、凭据、网站自动化、标注、二维码、逐标签音量和页面摘要都算面板。新面板只加进这一个函数。

不满足时这次不切换，并把该图标记到 `spaceHoverBlockedID`。指针离开这个图标再进入，才重新计时。松开鼠标或关掉面板之后，光标还停在原图标上，不要补切。

菜单用 `NSMenu.didBeginTrackingNotification`。通知在投递线程里同步调用 `noteMenuTracking`：取消 Space 等待和标签预览，并挡住当前图标。不要改成事后再跑一个 MainActor `Task`，菜单的跟踪循环不一定会跑它。`didEndTrackingNotification` 只减少 `menuTrackingCount`。

## 不要把图标从光标下滚走

指针在这排图标上时，悬浮切换和其他切换都不要把当前图标滚到居中。静止的光标会落到旁边的图标上，200ms 后再切走。判断只在 `spaceStripShouldCenter` 和 `spaceStripShouldCenterOnResize`。

首次显示、快捷键、菜单、同步，以及指针不在这排上时把侧栏拖窄，仍把当前 Space 滚进可见区域。

离开这排之后，先等 `setSpaceStripPointerInside` 里的那一小段时间，再认为指针已经离开。Space 切换会重绘侧栏，可能多报一帧离开；这段等待是为了不把图标滚走，也不要取消仍停在图标上的那次计时。

## 一切换就收起悬停卡片

`switchSpace` 在 Space 确实变了之后，取消 `sidebarPreviewTask` 并清掉 `sidebarPreviewTabID`。点击、快捷键和悬浮都走这里。不要只在悬浮那条路上收。

## 深浅

当前 Space 最深。未选中、并且这次悬浮可以计时时，比普通未选中略深。三档不透明度只写在 `SpaceIconButton`。不要再写一套透明度。资料库和加号不跟着变。

## 不要在等待里新开网页

这 200ms 不要调用 `controller`，也不要走打了 Tag 的预加载。没有窗口的加载会被 WebKit 丢掉；先挂进窗口再挪走会压住收藏格。悬浮只显示已经打开的页面。预加载规则见 [启动后加载打了 Tag 的网站](../arc-replica-development/references/runtime-and-performance.md#启动后加载打了-tag-的网站)。

## 何时停

用户说不要编译或不要打包时，改完这一次等待、底栏按钮和现有的居中判断就停。不要运行 `make build` 或 `make workspace-ui-checks`，也不要安装。没看过窗口就不要说悬浮已经顺。用户要求看窗口时，底栏回归仍用 [侧栏底部布局](../arc-replica-development/references/structure-and-assets.md#侧栏底部布局) 里的那两条命令。
