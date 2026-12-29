---
name: arc-sidebar-folders
description: >
  在 arc-replica 调整左侧导航里文件夹这一行、它下面的子项，以及文件夹的右键菜单和拖放反馈。
  用户说文件夹和标签分不清、展开或折叠时箭头和图标在跳、折叠了看不出里面有几项或装的是什么、
  嵌套几层看不出来、子项和上一级对不齐、层级导轨断开、右键菜单缺重命名或新建子文件夹、
  要全部展开或折叠、在文件夹里新建标签页、分屏打开、删除确认框没写清会移走什么、
  拖进文件夹不自动展开或看不出会落在第几层、展开或折叠时下面的行整张列表重画、
  开合之后滚动位置变了或文件夹行还停留在展开时的样子时使用。
  只扩展现有的箭头、图标、折叠计数、层级导轨、右键菜单、拖放反馈和开合动画，不改标签行的画法，
  也不改标签拖进文件夹后落在哪一行。用户没要求看到窗口时不要编译或打包。
---

# 侧栏文件夹行与层级

项目根目录是本文件所在目录的 `../..`。标签拖进文件夹后落在哪一行、取消拖动时怎么核对，见 [侧栏固定项与搜索定位](../arc-replica-development/references/runtime-and-performance.md#侧栏固定项与搜索定位)。文件夹图标的保存和更换，见 [侧栏自定义图标](../arc-replica-development/references/structure-and-assets.md#侧栏自定义图标)。标签行自己的选中、Tag 和关闭按钮，见 [侧栏标签的选中与 Tag](../arc-sidebar-tab-chrome/SKILL.md)。用方向键折叠文件夹、走进文件夹，见 [侧栏键盘走行](../arc-sidebar-keys/SKILL.md)。本文件规定文件夹这一行怎么画、子项怎么排、点它和右键它会发生什么。

形状以 [SidebarView.swift](../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 的 `entryContent`、`entryButton`、`folderSummary`、`folderRails`、`folderClick` 和 `folderMenu` 为准，颜色和圆角读 [DesignTokens](../../source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift) 里的令牌，不要在这里另写一套。动作用 [BrowserStore](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 的 `addSubfolder`、`renameFolder`、`toggleFolderTree`、`setFolderTreeCollapsed`、`newTab(in:)`、`openFolderInSplit` 和 `revealFolder`，规则在 [BrowserState](../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) 的 `folderTree`、`folderTreeIsOpen`、`setFolderCollapsed`、`toggleFolderTree`、`addFolder(titled:parentID:)`、`renameFolder`、`folderContents` 和 `openSplit`。

## 一行从左到右是箭头、图标、标题、摘要、数量

- **箭头**只有一个符号（`.forward`），折叠时朝右，展开时转 90°，过渡用 `.motionAnimation(Motion.quick, value: folder.collapsed)`。不要换回「折叠画一个、展开画另一个」的两个符号。箭头占固定宽度（`folderChevronWidth`），图标才不会随箭头左右跳。文件夹行不用普通行内左留白，箭头贴着这一行的左缘；分屏组、已保留项目和标签仍用普通留白。箭头比图标淡一级（`Ink.quaternary`），不进辅助功能树。
- **图标**跟着折叠状态走：没有自定义图标时，折叠是空心文件夹，展开是实心文件夹（`NativeArcIcon` 的 `fallback`）。用户设过的表情、图片或符号原样显示，不跟着变。
- **标题**用 `.medium`，和普通标签行区分开。文件夹行、分屏组行和已保留项目共用 `entryButton`，标题仍用 `Ink.secondary`。
- **摘要**只在折叠时出现：最多 3 个直接放在这一层的标签的网站图标，12pt、叠在一起，第一个盖在最上面。子文件夹里的标签不进来。
- **数量**只在折叠时出现在行尾：直接子项的条数，等宽数字、`Ink.quaternary`。展开后摘要和数量都不显示。

行的悬停是一层 `Surface.hover`，和标签行一样放在 `SidebarHoverReader` 里。

## 数量不是行名的一部分

`entryButton` 把辅助功能名字设成标题，数量放进辅助功能值，读成「N 项」，摘要图标整个不进辅助功能树。检查按标题找这一行（例如 `hittable(parent.title, in: window)`）；把数量拼进 `Text(title)` 或 accessibilityLabel，这些查找就落空。给 `entryButton` 加别的内容时按同样的规则处理。

## 子项在上一级里缩进

每一级的缩进等于箭头宽度加箭头与图标的间距（`folderIndent`），不是另取的一个数。文件夹行的箭头贴着行左缘，文件夹图标因此比普通标签靠左；子项自己仍有行内留白（`rowInset`），所以子项的网站图标比上一级的文件夹图标右移一个 `rowInset`。更深一层的文件夹再走一个 `folderIndent`，它下面的子项同样再内收一个 `rowInset`。改箭头宽度、间距或行内留白时，要一起看 `folderIndent`、`rowInset` 和检查期望，不要单独去调缩进。

缩进写在 `listRow` 的 `.entry` 上，文件夹里的标签和更深一层的文件夹都走这一处。这条关系由检查 `A folder's chevron starts flush with its row` 和 `A child sits one row inset inside its folder, at every level` 守着。

## 每个展开的祖先一条导轨

- `folderRails` 为子项的每一个展开的祖先画一条 1pt 竖线，位置在那个祖先箭头的正中，颜色用 `Fill.divider`。系统开着「增强对比度」时换成更深的一档（`Line.separator`）。
- 导轨画在行的最底层，悬停和选中都盖在它上面。它不接收点击，也不进辅助功能树。
- 竖线在行的上下各多伸 2pt，用来跨过表格的行距（`SidebarList` 的 `intercellSpacing` 高度是 3pt），相邻的子项才连成一条。改行距或 `SidebarListRow.height` 时一起看这里。
- 只有缩进过的行（`depth > 0`）才画导轨，顶层的文件夹和标签没有。

## 点这一行

- 普通点击折叠或展开这一个文件夹。
- 按住 ⌥ 点击展开或折叠整棵树：里面还有没开的就全开，全开着就全收（`toggleFolderTree`）。
- 双击重命名。第一下已经折叠了一次，第二下先折回去再弹输入框，所以双击之后展开状态不变。
- `folderClick` 靠 `NSApp.currentEvent` 读点击次数和修饰键，这两个值只在事件派发期间是对的。读屏或检查发来的按下没有这些值，永远按普通点击处理。悬停提示是 `folderHelp`。文件夹不是一个网站，不要把里面页面的域名写进这句；页面行的域名见 [侧栏悬浮提示](../arc-sidebar-hover-tip/SKILL.md)。

## 右键菜单

`folderMenu` 从上到下：

- **更改图标…**：和标签、收藏、Space 共用同一个选图面板。
- **重命名…**：`renameFolder` 弹输入框。首尾空白会被去掉，空名字保留原名。
- **新建子文件夹…**：`addSubfolder(in:)`。新文件夹挂在右键的这个文件夹下面，父文件夹会被打开，侧栏滚到新的一行（`revealFolder`）。新文件夹带着设置里「标记与文件夹」的默认图标和默认开合状态，没有排序号，排在有排序号的文件夹后面、没有排序号的标签前面。
- **在文件夹里新建标签页**：`newTab(in:)` 打开命令栏，下一次从命令栏**新开**的标签会作为固定标签放进这个文件夹，归位写在 `BrowserStore.open` 里。关掉命令栏就作废；命令栏切到的已有标签不会被移动。
- **在分屏中打开全部标签页**：`openFolderInSplit` 调 `openSplit`。一个标签只是选中它，两个用普通分屏，三个以上组成一个分屏组，挂在第一个标签所在的位置。别的 Profile 或别的 Space 的标签不进来。分屏组以前只能从 Arc 导入，现在本地也会建，`arcID` 留空。少于两个标签时这一项不可用。
- **展开全部、折叠全部**：`setFolderTreeCollapsed` 作用于这个文件夹和它下面所有的文件夹。
- **删除文件夹，保留内容…**：`confirmFolderDeletion`。确认框的文字由 `folderDeletionMessage` 拼，数的是直接子项（`folderContents`）：顶层文件夹写「移到侧栏顶层」，其余写「移到上一级」。确认后什么都不关闭，标签、子文件夹和分屏组只是上移一层。标题带省略号，和「删除 Space…」一致。

## 开合的动画

文件夹展开或折叠时，下面的行是被推开的，不是整张列表重画。`SidebarScrollView.replaceRows` 用 `SidebarListRow.change(from:to:)` 看出这次变化是不是「紧挨着一个文件夹的一段行被插入或移除」，再用 `isFolderToggle` 确认这个文件夹的开合状态确实翻了。两条都成立才用表格的 `insertRows` 和 `removeRows` 动画。

- 只有文件夹开合才动画。关闭一个标签、移除固定项、把标签放进文件夹、检查的夹具一次加几行，都还是整表重载。曾经一律动画，那几条路径上的检查就开始时灵时不灵。
- 首次填满列表、开着「减少动态效果」、或者变化的行超过 12 行时也重载。
- 列表的停靠位置在动画期间一直保持（`settling`），结束后和重载时完全一样：原来停在底部还停在底部，原来停在哪个偏移还停在哪个偏移。
- 动画之后要给可见的行换一次内容（`rehostVisible`）。整表重载时单元格会自己拿到新内容，行插入和移除不会；不换的话，折叠后的文件夹行还停留在展开时的样子。
- 不要在 `display` 里调用 `table.layoutSubtreeIfNeeded()` 提前出单元格。那样出来的行内容还没排好，合成点击会落空。

## 拖放的反馈

- 拖到文件夹上是一层强调色底。拖到折叠的文件夹上停一下，它会自己展开（`folderTargeted`，等 600ms）；离开或者松手就取消。
- 拖到标签上沿是插入线：这一行图标的位置先是一个圆点，后面跟着线。落点在这一行之前，和这一行同一层。
- 被拖起来的那一行留在原位并变淡（`trackDrag`，状态是 `SidebarList` 的 `dragging`）。它靠鼠标左键是否还按着判断拖动有没有结束，松手或完成放置就恢复。
- 这三处只经过构建，没有在窗口里验证过：检查工具做不了真实的鼠标拖动。改了这里要请用户拖一次。

## 验收

1. `make design-checks`：颜色和圆角只能是令牌。
2. 改了应用源码先构建应用，再跑 `make window-ui-checks` 和 `make workspace-ui-checks`，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。`swift build` 不会更新检查用的那个应用包。
3. 领域规则在 `FolderCommandChecks`（`make core-checks`）：改名、子文件夹、整棵树折叠、删除前的计数、两个和三个以上标签的分屏、新建文件夹的默认图标和开合状态。
4. 窗口里是 `checkFolderMenu`、`checkSidebarHierarchy` 和 `checkRowSlide`：`Folder menu offers rename, sub-folder, new tab, split and whole-tree folds`、`Fold all closes the folder and the folders below it`、`Expand all opens the folder and the folders below it`、`Option-click closes a folder together with every folder below it`、`Option-click opens a closed tree`、`Plain click folds only the folder itself`、`Double-clicking a folder opens rename and leaves its tree as it was`、`New sub-folder is filed under the folder it was made from and the sidebar moves to it`、`A new tab from the folder menu lands in that folder as a pinned tab`、`Closing that palette without opening anything drops the folder for the next new tab`、`Open all in split groups the folder's tabs and shows the group in the folder`、`Folder delete prompt counts what moves, to the top level or one level up, and cancel keeps it`、`Confirming a folder delete lifts its tabs and sub-folders without closing them`、`A folder's chevron starts flush with its row`、`A child sits one row inset inside its folder, at every level`、`A closed folder reads its count as its value, not as part of its name`、`Opening a folder slides its rows in and the list stays where it was`。
5. 夹具的行要先等它可点击再操作；状态一变就断言会时灵时不灵，见 [Agent 验收](../arc-agent-checks/SKILL.md#行要点得到先等它稳定)。重命名、新建子文件夹和删除确认会弹应用模态的提示框，要在动作之前上好定时器，见 [应用模态的提示框](../arc-agent-checks/SKILL.md#应用模态的提示框)。
6. 摘要图标由 `A closed folder reads its count as its value, not as part of its name` 顺带检查：折叠后行尾出现子页面的图标。导轨是否连成一条、拖放的三处反馈没有检查断言，只能看窗口确认。看不到截图时交给用户，不要把按代码推出来的样子写成对画面的观察。

## 还没有做的

下面是提议，用户还没有确认，不要当成已定的需求：给文件夹选颜色，让图标和导轨跟着变（要改数据模型）。往这个方向做之前先问用户做不做。

## 何时停

用户说不要编译或不要打包时，改完箭头、图标、摘要、数量、导轨、菜单和拖放反馈就停，不运行 `make debug`、`make runtime-checks`，也不安装。没看过窗口就不要说层级已经清楚。
