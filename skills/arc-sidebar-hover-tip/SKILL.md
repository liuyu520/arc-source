---
name: arc-sidebar-hover-tip
description: >
  在 arc-replica 调整左侧导航的鼠标悬浮提示。用户说悬浮只有标题、悬停预览写出了完整网址、
  要在提示里加上域名、不用显示全地址、分屏或收藏格的提示也要能看出是哪个网站时使用。
  只扩展现有的 SidebarHoverTip、行上的 help 和悬停预览卡片。
  不把提示改成完整网址，不按域名列例外，也不给还不会双击重命名的行加上重命名说明。
  用户没要求看到窗口时不要编译或打包。
---

# 侧栏悬浮提示里的域名

项目根目录是本文件所在目录的 `../..`。已关闭固定标签的空心标记、移除和撤销见 [侧栏固定项与搜索定位](../arc-replica-development/references/runtime-and-performance.md#侧栏固定项与搜索定位)。文件夹那句点击说明见 [侧栏文件夹行与层级](../arc-sidebar-folders/SKILL.md)。复制链接仍写完整网址，见 [侧栏快捷键与右键复制链接](../arc-replica-development/references/runtime-and-performance.md#侧栏快捷键与右键复制链接)。本文件只规定侧栏悬浮时给人看的那一句怎么拼。

文案只从 [SidebarView.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 的 `SidebarHoverTip` 出去。列表里的标签、收藏格、分屏组行上的 `.help`，以及 [FeatureGapOverlays.swift](../../source/Sources/ArcReplicaKit/Features/Workspace/FeatureGapOverlays.swift) 的 `SidebarPreviewCard`，都读这一处。不要在某一行另拼一套。

## 先写标题，再写域名，最后才是原有的操作说明

三条用换行分开。域名只取 `BrowserTab.displayHost`（也就是 `URL.displayHost`）。

- 没有主机名时不补这一行。`about:blank`、空地址就是这样。不要退回去写 `tab.url`。
- 只有一个域名，且和标题相同（忽略大小写）时，不再重复一行。
- 好几个域名按传进来的顺序去重（忽略大小写），用 ` · ` 连成一行。分屏组按 `tabIDs` 的顺序。
- IP 字面量要不要带端口，由 `displayHost` 决定。提示里不要再裁一次，也不要另写一套主机名。
- 路径、查询和 `#` 片段不进悬浮提示。

原版 Arc 的侧栏气泡第二行是 “Double-click to rename”。那句只在双击真的会重命名时才能出现。标签行目前双击不会重命名，不要为了像原版加上「双击重命名」。文件夹会，所以它的说明留在 `folderHelp` 里，不要搬进 `SidebarHoverTip`。

## 这些行用同一句

- **列表里的标签**用 `SidebarHoverTip.tab`。只有 `.pinned && suspended` 才在最后加上 `closedPinHint`（「右键菜单即可移除固定」）。单击仍应重新打开。
- **收藏格**用同一个 `tab`。
- **分屏组**用 `text(title:domains:)`，域名来自组里的各个标签。
- **停留后的预览卡片**用同一个域名行，不写 `tab.url`。标题和截图仍是原来的；这一页已经显示在窗口里时，卡片照旧不出现。

## 这些不是网站，不要补域名

- 文件夹的 `folderHelp`、关闭和归档按钮、静音和播放图标、Space 图标、已保留项目。它们说的是动作或种类，不是某一个主机名。
- 命令栏和 Type Travel 的 `searchTabDetail` 还要侧栏路径和 Profile。那不是这条悬浮提示，改悬浮时不要把它收成只剩域名。
- 右键「复制链接」、工具栏复制和二维码仍用完整 `tab.url`。悬浮提示改短，不改变复制出去的地址。

## 验收

窗口检查是 `The closed pinned tab offers the context-menu unpin hint` 和 `Reopening the pinned tab removes the unpin hint`。夹具地址是 `about:blank`，所以没有域名行。判断用 `accessibilityHelp` 是否包含 `SidebarHoverTip.closedPinHint`：关着的固定标签要包含，重新打开后不能再包含。不要改回「整段提示等于这一句」，否则标题一加进去检查就失败。

## 何时停

用户说不要编译或不要打包时，改完 `SidebarHoverTip`、这几处 `.help` 和预览卡片就停。没在窗口里看过悬浮，就不要说气泡已经换行，或域名已经露出来。
