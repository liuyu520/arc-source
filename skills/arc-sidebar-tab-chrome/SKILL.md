---
name: arc-sidebar-tab-chrome
description: >
  在 arc-replica 调整左侧标签的选中态和 Tag 样式。
  用户说选中和 Tag 不和谐、琥珀色整行、标记贴在侧栏边缘、标记行看不出暖色、暖色压到了网址样式的底、
  标记中心的取色检查失败、收藏格或分屏组的高亮、
  指针停在行上没有反馈、悬停和选中分不清、网址样式底被看成当前页、
  已关闭的固定标签和打开的分不清、想只看打了标记的标签、开着增强对比度时暖色底看不清、
  选中的行没有底、选中底不跟着选择走、滑动时出现两块选中底时使用。
  只扩展现有的浅槽、胶囊、暖色、对比描边、滑动的选中底和「已标记」开关。不把 Tag 画回整行实色，
  不改标记的保存、预加载或关闭按钮。
  用户没要求看到窗口时不要编译或打包。
---

# 侧栏标签的选中与 Tag

项目根目录是本文件所在目录的 `../..`。标记怎么保存、右键菜单作用到哪一个标签、重新继承后标记还在不在，见 [侧栏 Tab 标记与行高亮](../arc-replica-development/references/runtime-and-performance.md#侧栏-tab-标记与行高亮)。启动后打开这些网站，见 [启动后加载打了 Tag 的网站](../arc-replica-development/references/runtime-and-performance.md#启动后加载打了-tag-的网站)。本文件只规定这几种状态在侧栏上怎么分开画。

## 三种状态不要共用一块底

选中、Tag、网址样式是三件事。形状和尺寸以 [SidebarView.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 的 `tabSurface`、`tabTag` 和 `SidebarTabChrome` 为准，颜色和圆角读 [DesignTokens](../../source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift) 里的令牌。不要在技能里再写一套透明度或色值。

- **选中**是冷白色浅槽。普通行、收藏格和分屏组行用同一种浅槽；收藏格未选中更淡，选中更亮。选中的标题字重略加重（`.medium`）、颜色更深。不要靠加粗描边表示「当前页」。
- **Tag** 是一枚不透明的胶囊加一层暖色。胶囊缩进行内，不贴在侧栏边缘；颜色只读 `SidebarTabChrome.tagHex`，两端全圆，收藏格里比列表行里长一点。它盖在浅槽、网址样式底或空白上，选中与否都不改它的粗细。暖色从 `SidebarTabChrome.tagWash(highContrast:)` 起、向右淡出，只在行没有网址样式底时画：有规则色时那块底就是身份，取样也读它。暖色压在浅槽和悬停之上、阴影和对比描边之下，淡到标题的墨色不用跟着变。系统开着「增强对比度」时暖色加深一档。胶囊不接收点击，点行仍然是切换标签。
- **网址样式**的底色仍是规则色。只有这块底存在时，选中才加一圈对比描边。没有样式色时不要加这圈描边。
- **悬停**是比浅槽更淡的一层，指针停在普通的行、文件夹或分屏组行上时出现，离开就退。它和选中是两个令牌（`Surface.hover` 与 `Surface.selected`），不要让悬停变成选中。关闭按钮平时很淡，指针停在这一行或这一行选中时才变清楚；它一直在，键盘和辅助功能都还能点到。悬停状态放在 `SidebarHoverReader` 里，免得整张列表跟着重画。
- **已关闭的固定标签**比打开的安静一档：标题用 `Ink.tertiary`，图标变淡，图标角上的空心圆点不变。有网址颜色时文字仍用规则自己的颜色。这是「留着以后再打开」，不是选中也不是 Tag。关闭和它的辅助功能值见 [侧栏标签关闭按钮](../arc-replica-development/references/runtime-and-performance.md#侧栏标签关闭按钮)。

琥珀色的整行实色仍然不要：它盖过选中，也分不清「标记」和「当前页」。暖色是会淡出的渐变，不是那块实色。

挂起固定项的空心圆点、文件夹拖放的强调色、分区标题、网站图标和关闭按钮都不是这三种状态。不要跟着改它们的形状或出现条件。

## 选中底是列表共用的一块

列表里的行不自己画选中的浅槽。整张列表只有一块 `SidebarSelectionBlock`，放在裁剪视图里、表格的下面（`SidebarScrollView`），所以它跟着内容滚动，也会被列表的边缘裁掉。行通过 `tabSurface(..., sliding: true)` 把选中的底和它的阴影让给这一块，自己只画悬停的淡底、Tag、网址样式底和对比描边。

- 选择从一行移到另一行时，它从旧行滑过去，约 0.2 秒；行自己移动之后（滚动、开合文件夹）它直接落到新的位置。开着「减少动态效果」时不滑。
- 它落在哪一行由 `SidebarView.selectionBlockRow` 决定：选中标签的那一行。选中的行有网址样式底时不出这一块，那一行照旧画自己的颜色。
- 行单元格的 `frame` 是相对它所在的行视图的，不是相对表格。放进裁剪视图之前要先换算到表格坐标（`cell.convert(cell.bounds, to: table)`），否则整块会落到列表最顶上。
- 不要给某一类行重新加上自己画的选中底，滑动时会看到两块。

这三条由检查守着：`The selected well sits on the selected row and spans the list`、`The selected well follows the selection and leaves no well behind`、`A row with a URL color keeps its own fill and gets no well`。

## 「已标记 N」是一个开关

- 固定区和 Today 的标题旁各有一个「已标记 N」（`taggedChip`），数的是当前 Space 里这一区打了标记的标签（`taggedCount`）。
- 两个开关拨的是同一个状态 `BrowserStore.sidebarTagFilter`，一拨整个侧栏都只看已标记的行，不分区。它不随会话保存。
- 开着时只留打了标记的标签行，以及往下能走到已标记标签的文件夹；这些文件夹一律展开，好让里面的行露出来。空白的「将常用标签固定在这里」提示不显示。规则在 `SidebarListRow.rows(in:)`，列表和 [键盘走行](../arc-sidebar-keys/SKILL.md)用的是同一份。
- 标题上的总数不跟着变。开了开关却什么都看不到时，先看固定区是不是折叠着：开关不改变分区的折叠状态。

## 辅助功能和取样

行的辅助功能值仍由 `tabAccessibilityValue` 组合，「已标记」留在值里。胶囊的 identifier 见 [Agent 验收](../arc-agent-checks/SKILL.md)。

窗口里 Tag 的颜色由 `sidebarTagMarkVisible` 取胶囊中心，对照 `SidebarTabChrome.tagHex`；它还要求标记宽不少于 3pt、高不少于 8pt。所以胶囊不能画成空心、渐变或半透明，也不要让描边或暖色盖住中心。网址样式仍由 `sidebarAppearance` 取行内留白或收藏格内部，这也是暖色要让开有样式底的行的原因。不要把其中一种取样改去量另一种状态。这两条关系各有检查守着：`A Tag tints the fill of a row that has no URL color` 用 `rowFill` 比较加标记前后的底色，`A Tag leaves the URL color of a styled row untouched` 用 `sidebarAppearance` 取规则色。开关由 `The headings offer a「已标记 N」switch that counts the tagged pinned tabs`、`「已标记」 leaves only the tagged rows on screen`、`「已标记」again brings the other rows back` 守着。步骤和命令见 [侧栏 Tab 标记与行高亮](../arc-replica-development/references/runtime-and-performance.md#侧栏-tab-标记与行高亮)。

## 还没有做的

多种颜色的 Tag 还没有。多色要改 `BrowserTab` 上只记有无的标记，以及跟随和重新继承时接回标记的逻辑，属于数据改动，先请用户定。

## 何时停

用户说不要编译或不要打包时，改完浅槽、胶囊、暖色、「已标记」开关和现有取样就停。不要运行 `make debug`、`make runtime-checks`，也不要安装。没看过窗口就不要说侧栏已经和谐。
