---
name: arc-sidebar-width
description: >
  在 arc-replica 维护侧边栏的悬停宽度。悬停 600 ms 展开、移出延迟收窄、选中 Tab 立即回到半宽、
  点击后又弹开、重新进入无法展开、半宽布局异常或宽度偏好被覆盖时使用。
---

# 侧边栏悬停与选中后收窄

## 根据触发动作选择入口

- 鼠标在侧栏（含分隔条）内连续停留 300 ms 后开始展开。栏内移动不重置计时，提前移出会取消展开，下次进入重新计时。普通移出延迟 180 ms 收窄，拖动、按键未松开或菜单跟踪期间继续等待。两种延迟共用 `updateSidebarHover` 的 `sidebarHoverTask`，收窄前重新进入会保持展开。[WorkspaceView.swift](../../source/Sources/ArcReplicaKit/Features/Workspace/WorkspaceView.swift)
- 点击 Today、固定标签（含文件夹内）、收藏格、分屏组，或从菜单重新打开固定标签，都走 `BrowserStore.selectFromSidebar`。它复用 `select`，核对目标标签或活动分屏组后发送 `sidebarTabActivated`。重复点击当前标签也要触发。仅监听选中 ID 变化会漏掉重复点击，还会误伤键盘和程序切换。[SidebarView.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [BrowserStore.swift](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- 已标记标签由 `scheduleTaggedHoverSelect` 在停留选中时走同一入口，设置里关掉悬浮切换后不再选中。普通行悬停只预览。关闭、归档、折叠文件夹和切换 Space 各自处理，避免在整个侧栏的点击手势上触发收窄。[BrowserStore+Migrated.swift](../../source/Sources/ArcReplicaKit/State/BrowserStore+Migrated.swift)

## 收窄后保持稳定

`WorkspaceView` 收到选中事件时取消 `sidebarHoverTask`，直接调用 `applySidebarHover(false)`。即使在展开前选中，也不会有延迟回弹。保留 `SidebarHoverTrackerView` 对指针实际位置的记录，只清除 `sidebarHoverExpanded`。指针留在半宽范围内移动时保持收窄，真正移出再进入才重新计时。出现回弹时先查跟踪视图是否被重建或错误重置。

宽度统一经 `targetSidebarWidth` 和 `syncSidebarWidth` 计算和应用。先按窗口限制求展开宽度，再取一半。拖动分隔条、Type Travel 查询非空或 VoiceOver 开启时保留展开宽度。紧凑布局按实际宽度与 `ReplicaTheme.sidebarCompactLayoutWidth` 比较，较宽的侧栏即使减半仍可显示完整控件。悬停和选中只改显示宽度，保存偏好沿用[分隔条拖拽与双击](../arc-replica-development/references/structure-and-assets.md#侧栏与分屏拖拽宽度)。整栏显隐见[侧栏快捷键](../arc-sidebar-keys/SKILL.md)。

## 验收

复用 [RuntimeUIRunner.checkSidebarHoverWidth](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)。项目根目录的入口为 `python3 tools/validate_runtime.py --sidebar-hover`，读取已构建应用。先核对应用与当前源码匹配。该夹具会移动系统指针，仅在允许此类窗口操作时运行。受限时说明窗口用例未运行。

1. 在展开行的左半边点击，确保收窄后指针仍在栏内。核对目标已选中，默认环境下选中后 150 ms 内分隔条开始移动，最终停在半宽。点击右半边可能因边界移动产生自然移出，掩盖缺陷。
2. 栏内移动仍保持半宽。快速划过后等待超过 300 ms，确认没有迟到的展开。再进入并连续悬停，核对满 300 ms 才开始展开、移出仍延迟收窄，且保存的宽度偏好不变。
3. 涉及选中入口时补查重复点击、收藏格、分屏组和已标记标签停留选中。用普通悬停预览和键盘切换作对照，确认它们不会触发选中收窄。
