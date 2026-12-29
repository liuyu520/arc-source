---
name: arc-navigation-hold
description: >
  在 arc-replica 调整左上角后退、前进或重新载入。用户说长按后退、长按前进、
  按住查看当前页历史、点历史里的某一行要跳过去、右键或按住 Control 没弹出记录、
  读屏把按钮读成 Back 或 refresh、检查报 `Missing or inactive button: command.back`、
  长按重新载入要选从源站重新载入或停止载入时使用。
  只扩展现有的短按命令和同一份长按菜单。不另做浏览历史库，不按网址列例外。
  用户没要求看到窗口时不要编译或打包。
---

# 左上角导航按钮的短按和长按

项目根目录是本文件所在目录的 `../..`。地址栏「复制」「编辑」、分屏确认和工具栏间距见 [工具栏按钮与地址栏复制](../arc-replica-development/references/runtime-and-performance.md#工具栏按钮与地址栏复制)。全库浏览历史不是这个菜单。本文件只规定后退、前进和重新载入怎么区分一下和按住。

## 短按仍是原来的命令

[NavigationHoldButton](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) 的一下、辅助功能激活都走 `store.perform`。后退、前进、重新载入、停止载入仍是现有的 `BrowserCommandID`。没有可走的方向时那个按钮保持禁用，不要为了能长按而把它点亮。

正在载入时，重新载入按钮的短按是停止载入。标识和可访问性标题跟着可见命令走，仍是 `command.<BrowserCommandID>`，标题仍是命令标题。

辅助功能到不了视图：纯图片的 `NSButton` 暴露的是它的 cell。所以标题和 identifier 同时设在 cell 上（`applyAppearance`），按下由 `NavigationHoldCell` 交给视图，视图再把命令放到下一轮事件循环派发。去掉其中任何一样，工作区套件会停在 `Toolbar Back returns to the first document`，或者从一开始就找不到 `command.back`。原因和实验做法见 [界面绘制](../arc-ui-paint/SKILL.md)。

## 长按、右键、按住 Control 是同一份菜单

按住约 0.4 秒才出菜单。这段等待只写在 `trackPress` 里的那一次 `nextEvent`。未满就松开，并且指针还在按钮里，就是短按。拖出按钮再松开，既不导航也不开菜单。不要再加一个定时器。

右键和按住 Control 再点调用同一个 `showHoldMenu`。验收用 `RuntimeUIRunner.openNavigationHoldMenu` 走右键，不要在检查里干等这 0.4 秒，也不要为检查再写一套菜单。工作区套件不点视图，它通过辅助功能按下这三颗按钮（`Toolbar Back returns to the first document`、`Toolbar Forward returns to the second document`），两条路径都要保持可用。

没有可点的行就不要弹出空菜单。

菜单打开时记下的会话必须仍是当前控制器。切走标签之后，迟到的选择不要作用到新页面。

## 后退和前进看的是这一页的会话记录

两颗按钮弹出同一份列表，来自当前页的 back-forward list，不是资料库里的浏览历史。读和跳都走 [PageWebView](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift) 上的 `sessionHistoryRows` / `goToSessionHistory`，再进 `ARWebSessionHistory` / `ARWebGoToSessionHistory`。挂起的页面会让 WebKit 抛异常；异常留在这条 Objective-C 里接住，Swift 不要直接碰会抛的调用。读不到列表时菜单不打开，短按仍可走原来的后退或前进。

实验内核没有这份列表。基类 `pageHistory()` 为空就够了，不要为 ArcCore 再抄一份历史栈。

顺序是先到后到：更早的在上，当前文档打勾且不能再点，更新的在下。点某一行用距当前项的步数跳过去，一步是紧邻的那一页。不要连按 `goBack` 或 `goForward`。

当前项两侧各留最近 10 条，写在 `visibleHistory`。更远的不另做「更多」行。标题空了才用主机加路径，过长在 `PageHistoryEntry.label` 截断。提示里可以放完整网址，不要把用户的真实网址写进技能、报告或夹具。

行标识是 `page-history.<back|current|forward>.<steps>`，当前行的步数是 0。表见 [Agent 验收](../arc-agent-checks/SKILL.md)。不要再发明一套。

## 重新载入的长按是另外几种载入

不要把会话历史塞进重新载入。长按只放已经有的命令：正在载入时加上停止载入，然后是重新载入和从源站重新载入。原生会话没有从源站重新载入就不显示那一行。短按规则不变。

## 检查不要把页面留错

界面检查在 `IntegrationRunner` 里，跟着 `python3 tools/validate.py` 走。夹具仍是回环上的 Fixture One / Fixture Two。顺序必须是：

1. 还在第二页时，先对没有图标链接的侧栏图标，再对只有密码框的焦点。
2. 然后才读会话历史、打开后退菜单和重新载入菜单。
3. 用后退菜单跳回第一页，这时才断言原生后退列表。
4. 前进菜单必须能回到第二页，再从后退菜单回到第一页。回到第一页之后才能做登录库检查。

跳回第一页之后不要再找「Fixture Two」，也不要再调用一次 `goBack()`。那会离开登录文档。不要为了这条菜单改登录、钥匙串或自动回填。

用户说不要编译或不要打包时，改完这三颗按钮、会话历史读取和跳转就停。没看过窗口就不要说长按已经顺。用户要求看窗口时，用上面的 `python3 tools/validate.py`。
