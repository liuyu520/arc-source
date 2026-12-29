---
name: arc-ui-paint
description: >
  在 arc-replica 改界面的颜色、圆角、阴影、悬停或选中反馈、动效时使用。
  用户说侧栏或工具栏配色不统一、改一处颜色要改十几个地方、design-checks 报 “design tokens” 有内联值、
  悬停或选中要有过渡、要遵从系统「减少动态效果」、给页面卡片或浮层加阴影后 Space 配色检查失败、
  工具栏自绘按钮读屏读出 Back 或 More、按 identifier 找不到工具栏按钮、
  改完界面后检查结果和改动前一模一样时使用。
  只用 DesignTokens 里已有的令牌和现有的取样检查，不另起一套色值，不放宽取色检查。
  设置页的章节和目录见 arc-settings-outline。用户没要求看到窗口时不要编译或打包。
---

# 界面绘制：令牌、动效与自绘按钮

项目根目录是本文件所在目录的 `../..`。布局尺寸（侧栏宽度、工具栏内缩、页面圆角）仍在 [ReplicaTheme](../../source/Sources/ArcReplicaDesign/Theme/ReplicaTheme.swift)，这里不重复。设置页的章节和目录见 [设置章节与目录](../arc-settings-outline/SKILL.md)。命令怎么选、为什么先构建，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。本文件只规定界面用什么画、怎么动，以及自绘的 AppKit 按钮怎样被辅助功能读到。

## 颜色和圆角只用命名令牌

取值只写在 [DesignTokens.swift](../../source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift)。技能和文档里不要再抄一份透明度，用到时读那个文件。

| 要画的东西 | 用哪个 |
| --- | --- |
| Space 底色上的文字和图标 | 选中的一行 `Ink.primary`；普通的行和地址 `Ink.secondary`；占位、底栏图标、媒体状态 `Ink.tertiary`；分区标题、快捷键提示 `Ink.quaternary`。一行在两档之间切换用 `Ink.selected(_:)` |
| Space 底色上的白色叠加 | 输入框 `Surface.field`；指针下的行 `Surface.hover`；收藏格 `Surface.tile`，指针下换 `Surface.tileHover`；选中的行、分屏组 `Surface.selected`；白色表面的亮边 `Surface.edge` |
| 线 | 页面卡片和浮层的边 `Line.hairline`；控件之间的分隔 `Line.separator`；侧栏分区之间的分隔 `Fill.divider` |
| 变暗 | 命令栏背后 `Fill.scrim`；Peek 背后 `Fill.scrimDeep`；选中的结果行和键帽 `Fill.subtle` |
| 阴影 | 选中的行 `DropShadow.row`；页面卡片 `.card`；浮起的卡片 `.floating`；命令栏 `.panel`。可能没有阴影时传 `nil` |
| 圆角 | 键帽和色块 `Radius.xs`；输入框、行、凹槽 `.sm`；侧栏搜索框和查找栏 `.md`；材质卡片 `.lg`；浮层 `.xl`；收藏格和命令栏 `.xxl`；起始页插画 `.hero`。页面卡片仍用 `ReplicaTheme.pageCornerRadius` |
| 字号 | `TypeScale.caption`、`.body`、`.callout`、`.headline`、`.title`。目前只在取值原本就一致的地方换了，没有检查 |

- 应用固定为浅色外观（[AppDelegate.swift](../../source/Sources/ArcReplicaKit/Application/AppDelegate.swift) 里的 `NSApp.appearance`），所以令牌是固定值，不随系统外观变化。要支持深色，得同时给 Space 底色准备深色版本；只让墨色变白，浅色底上就会出现白字。
- 新取值先并入相邻的一档。相邻两档相差不到 0.05 时肉眼分不出来，不值得多一档。确实只此一处，才在该行写 `paint-raw`。
- 设置和资料库在普通的窗口背景上，用系统的 `.primary`、`.secondary`、`.quaternary` 和 `.accentColor`。上面这些白色叠加是为 Space 底色调的，放到那里看不见。

`python3 tools/check_design_tokens.py`（已并入 `make design-checks`）拒绝 `ArcReplicaKit/Features` 里内联的 `.black.opacity(`、`.white.opacity(` 和数字圆角。它只认写法，认不出含义：换个写法绕过去，等于没有令牌。

## 动效

视图自己的状态变化用 `.motionAnimation(Motion.quick, value:)`；滚动和跳转用 `withMotion { … }`。系统开启「减少动态效果」时两者都不做动画。不要再直接写 `.animation` 或 `withAnimation`。

侧栏列表里有两处动效不在 SwiftUI 的视图里，而在 AppKit 那一层：文件夹开合时行的插入和移除（`NSTableView` 的 `insertRows` 和 `removeRows`），以及选中的那一块底在行之间移动。它们用 `NSAnimationContext.runAnimationGroup`，时长是 `SidebarScrollView.rowAnimation`。「减少动态效果」要自己判断（`NSWorkspace.shared.accessibilityDisplayShouldReduceMotion`）：开着就直接重载或直接落位。`.motionAnimation` 和 `withMotion` 管不到这一层，别以为它们已经代劳了。两处的规则分别见下面两个侧栏技能。

行内的悬停放在 `SidebarHoverReader` 里（[SidebarView.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift)）。`SidebarView` 是 `Equatable`，由 store 的输入重建；悬停放在子视图里，才不会让整张列表跟着重画。设置目录的行复用同一个。文件夹行的箭头、折叠计数、子项缩进和层级导轨见 [侧栏文件夹行与层级](../arc-sidebar-folders/SKILL.md)，标签的胶囊和暖色见 [侧栏标签的选中与 Tag](../arc-sidebar-tab-chrome/SKILL.md)，键盘焦点环见 [侧栏键盘走行](../arc-sidebar-keys/SKILL.md)。

## 取样检查守护的约束

页面卡片离窗口右缘 10pt。`RuntimeUIRunner.windowBackground` 在离右缘 5pt 处取一小块像素，要求等于当前 Space 的颜色，每个通道相差不到 0.015。`DropShadow.card` 的半径因此保持在 2.5pt：阴影一变大就压暗这块留白，`Choosing a Space preset repaints the open workspace` 和 `Switching Spaces renders their individual colors in the same window` 随之失败。

遇到这种失败改绘制，不要放宽容差。留白本来就该是干净的 Space 颜色，检查量的是这条设计约束。其它取样也一样：先弄清检查量的是哪一种状态，再决定改界面还是改检查。

## 自绘的 AppKit 按钮要被辅助功能读到

纯图片的 `NSButton` 在辅助功能树里暴露的是它的 cell，不是视图。视图上的 `setAccessibilityLabel`、`setAccessibilityIdentifier`，以及视图自己重写的 `accessibilityPerformPress`，读屏和按 identifier 查找的检查都到不了。症状是按钮被读成符号的英文名（`Back`、`More`），检查报 `Missing or inactive button: command.<id>`。

- 名字和 identifier 同时设在 cell 上。页面菜单按钮在 `PageMenuControl.makeNSView`，导航按钮在 `NavigationHoldButton.applyAppearance`（载入中会在重新载入和停止载入之间换命令，所以要跟着刷新）。视图上的那份留着：`openNavigationHoldMenu` 这类按视图查找的检查还在用。
- 辅助功能按下交给视图处理，命令放到下一轮事件循环再派发。按下紧跟在一条导航之后时，同步执行的后退或前进会被 WebKit 拒绝；改成下一轮派发之后，工具栏后退和前进两项检查才通过。入口是 `NavigationHoldCell.accessibilityPerformPress`。三个按钮的短按和长按见 [左上角导航按钮的短按和长按](../arc-navigation-hold/SKILL.md)。
- 这类结论来自实验，不靠猜。需要时写一个临时脚本，建几个不同写法的 `NSButton`，放进窗口后打印 `contentView.accessibilityChildren()` 的角色、标签和 identifier，再决定改哪里。临时脚本不要留在仓库里。

## 验证

1. `make design-checks`：令牌检查和设计资源检查。
2. 改了应用源码就先构建，再跑 `make window-ui-checks` 和 `make workspace-ui-checks`，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。这几条命令都不会自己构建。
3. 结果从当次报告读，通过数不写进技能。窗口套件里 `checkSnapshotEdits` 的四项检查（`Preview selection exports the blue source pixels at (200.0, 400.0)`、`Annotation hits the selected blue patch at (200.0, 400.0)`，以及同样两句在 (600.0, 200.0) 的两项）在界面绘制改用令牌之前的构建上同样失败，原因没有排查。它们把网页视口改成两种尺寸后截图取色；同一轮里 `A real page snapshot is not blank` 是通过的，所以出问题的是改尺寸之后的那一步，不是截图本身，也和界面绘制无关。判断有没有引入回归，看的是这四项之外的失败项，以及报告里的 `executable_sha256` 确实换了。
4. 看不到截图时（当前模型不支持看图），不要把从代码推断的观感写成对画面的观察。以检查输出和无障碍探针为准，需要人看的地方交给用户。

## 「增强对比度」

侧栏用 `colorSchemeContrast` 读系统设置：开着时 Tag 的暖色底加深一档，文件夹的层级导轨换成 `Line.separator`（`SidebarView` 的 `highContrast`）。取样检查量的是胶囊中心和规则色，不量这两处，所以开关不影响它们。目前只有侧栏按这个设置分了档，别处要做时沿用同一个环境值，不要另读系统偏好。

这个分支要改系统设置才看得到，检查工具验证不了。改了它要请用户开着「增强对比度」看一次，不要把「构建通过」写成「已经生效」。

行内留白还没有令牌，各处的水平和垂直内边距仍是各写各的。这一项是提议，用户还没有确认。

诊断、原方案和已经做到哪一步，见 [UI/UX 方案](../../docs/UI-UX-PLAN.md)。

## 何时停

用户说不要编译或不要打包时，改完令牌、动效和自绘按钮就停，不运行 `make debug`、`make package`，也不安装。没看过窗口就不要说界面已经统一。
