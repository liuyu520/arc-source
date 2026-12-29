---
name: arc-web-context-menu
description: >
  在 arc-replica 维护 WebKit 网页右键菜单的功能行和 Inspect Element 快捷键。
  适用于调整检查元素等菜单行的样式、让菜单显示自定义键位，以及排查 ⌥⌘I
  检查了错误的分屏、独立检查器窗口无法关闭或停靠面板被网页盖住。
---

# 网页右键菜单与检查器快捷键

右键菜单缺少检查项时，先查页面视图的 WebKit 配置。[网页右键检查元素](../arc-replica-development/references/webkit-navigation.md#网页右键检查元素)

## 菜单仍由 WebKit 生成

不要自己重做右键菜单，也不要按当前选中标签转发。`PageWebView.willOpenMenu` 在菜单出现前调用 `WebContextMenuChrome.distinguishTools`。下载用的网页不是 `PageWebView`，不要给它套这层。侧栏、应用主菜单和实验 ArcCore 也不走这里。

## 谁换成功能行

两类都在 `WebContextMenuChrome.distinguishTools` 中复用命令定义和 `FeaturedMenuRow`。

- **检查元素。** WebKit 在链接、图片、选中文字和输入框上都使用 `WKMenuItemIdentifierInspectElement`。这一行沿用系统本地化的标题和点击目标，从 `toggleWebInspector` 命令读取图标和当前快捷键。默认的 `⌥⌘I` 在检查器打开后可再次按下关闭。
- **已经标了 `featuredMenu` 的命令。** 会打开自己的面板，或把标签移回 Today。符号用该命令自己的 `BrowserSymbol`。网页右键里若出现这种命令，挂同一块 `FeaturedMenuRow`。

子菜单要先递归进去。父行自己有下级菜单，不能挂自定义视图，否则点不开下一级。

## 谁保持系统行

可勾选的行留着系统勾，例如媒体统计；`state` 不是关着的不要换。后退、停止、重新载入、复制、下载仍是系统行。扩展或页面自己加的行（例如「生成二维码」）没有上面的标识，也不要按标题去改。

新增一条会打开面板的 WebKit 行时，在 `distinguishTools` 中把系统标识对应到已有命令，并沿用命令的图标。可勾选的行继续显示系统勾选标记。

## 快捷键打开或关闭检查器

- 在 `BrowserCommands` 维护 `toggleWebInspector`。默认键位为 `⌥⌘I`，导入 Arc 键位使用 `toggleDevTools`。菜单提示读取 `effectiveShortcut(in:)` 并使用 `BrowserShortcut.display`，长按时复用 `flapsOnKeyRepeat`。右键点击仍交给原菜单项的 action，让 WebKit 检查鼠标命中的元素。[命令定义](../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) · [菜单行的绘制与点击](../arc-replica-development/references/runtime-and-performance.md#功能行与普通行)
- 快捷键从当前键盘窗口找目标。分屏优先取有焦点的网页，焦点进入停靠面板时沿同一页面容器找回所属网页。独立检查器成为键盘窗口时，从窗口代理取回原检查器。`WebInspector` 会检查私有接口是否可用，并按 WebKit 的实际 `isVisible` 调用 `show` 或 `close`，这样也能关闭从右键打开的面板。[WebInspector](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebInspector.swift)
- 停靠后若网页盖住面板，检查 `PageSurfaceView.pinHostedPages()` 和 `WebController.pinWebViewToSurface(force:)` 两处。两者都以 `dockedInspector` 判断是否把尺寸交给 WebKit。关闭后，网页应恢复到容器的完整大小。[页面容器](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift) · [网页控制器](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift)

## 窗口验收

复用已有的 `second-space` 工作区场景。它让未选中的分屏获得网页焦点，发送快捷键并核对只有该窗格的检查器开关。随后改键，点击真正的右键菜单行，检查新键提示、旧键释放、新键关闭以及关闭后网页仍可点击。用停靠模式检查两块视图没有重叠，用独立窗口模式检查第二次按键发给当前键盘窗口。[工作区用例](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

改动应用源码后，从项目根目录构建并运行该场景。只更新技能说明时，校验文档和链接即可。

```sh
make debug
ARC_REPLICA_UI_REPORT_DIR="$(mktemp -d)" python3 tools/validate.py --workspace --scenario second-space --foreground
```
