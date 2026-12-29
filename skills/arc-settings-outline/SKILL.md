---
name: arc-settings-outline
description: >
  在 arc-replica 给设置页加一项设置、调整设置分组或顺序、改左侧目录和目录搜索、改章节标题或作用范围说明，
  或给设置补界面检查时使用。
  用户说设置太难找、看不出一项设置对所有 Space 还是只对当前 Profile 生效、点目录的一章没有滚过去、
  搜不到某个设置、想把设置做成独立窗口或分页、改完设置后原有的设置检查失败、
  想给标记或文件夹加开关时使用。
  只在现有的章节和目录上扩展，所有控件留在资料库的 sheet 里，不另起设置窗口，不改设置背后的逻辑。
  改完设置要有撤销提示或作用范围标签，见 arc-settings-feedback。
  用户没要求看到窗口时不要编译或打包。
---

# 设置章节与目录

项目根目录是本文件所在目录的 `../..`。设置背后的规则（Profile、归档时间、云同步、删除确认）各见 [Arc Replica 开发](../arc-replica-development/SKILL.md) 的任务索引，删除确认见 [资料库设置里的删除确认](../arc-replica-development/references/runtime-and-performance.md#资料库设置里的删除确认)。界面用什么颜色和圆角见 [界面绘制](../arc-ui-paint/SKILL.md)。本文件只规定设置在窗口里怎么排、怎么找、怎么验。

## 所有控件都在一张表单里

设置仍在资料库的 sheet 里（`LibraryView` 的「设置」分段），是一张 `.grouped` 的 `Form`。没有独立窗口，也没有按类别分页：现有的界面检查都在主窗口的 `attachedSheet` 里按标题或 identifier 找控件，控件一旦不在这个 sheet 的视图层级里，这些检查就全部失效。要分页或独立窗口，得先把这些检查改成先选类别再找控件。

[SettingsView](../../source/Sources/ArcReplicaKit/Features/Settings/SettingsView.swift) 的 `settingsForm` 把表单排成章节，顺序写在 [SettingsCategory](../../source/Sources/ArcReplicaKit/Features/Settings/SettingsCategory.swift) 的 `all` 里：通用、外观、Spaces 与 Profile、标签页、搜索、链接分流、快捷键、隐私与安全、资源缓存、密码与通行密钥、Boost、同步。每个章节由 `settingsCategory(_:)` 生成：先是标题行 `SettingsCategoryHeading`，再是这个章节的 Section。

## 加一项设置

1. 先定它属于哪个章节，再看它改的是全局、当前 Space、当前 Profile 还是当前网站。章节的作用范围写在 `SettingsCategory.scope`，目录行和章节标题都读它。新设置的作用范围和所在章节对不上时，不要硬塞进去。
2. 控件放进该章节已有的 Section。需要新的 Section，就在 `settingsForm` 里该章节的 `content` 中加一个独立属性，和 `passkeySections`、`boostSections` 这些并列。不要把 Section 直接写回 `settingsForm`。
3. 原来集中在 `FeatureGapSettings` 的几段是按章节拆开的：它接收一个 `group`，每个章节放一个实例。实例一直留在层级里，各自的状态（没保存的快捷键、站点搜索的输入）不会因为看别的章节而丢。新的一段照此加一个 `group`。
4. 把设置的名称加进该章节的 `keywords`。目录搜索只匹配章节标题和 `keywords`，不匹配控件本身。
5. 新控件两样都加：给人看的中文标题，和 [InterfaceID](../../source/Sources/ArcReplicaKit/UI/InterfaceID.swift) 里的 identifier。

目录顶部的搜索框只过滤目录里的章节，选中一章就滚过去。按控件定位到具体某一行，以及给 Profile 作用范围的章节加「正在编辑哪个 Profile」的选择条，都还没有做；[UI/UX 方案](../../docs/UI-UX-PLAN.md) 的 3.1 节是原方案。侧栏密度三档也还没有做，是提议，用户还没有确认。

## 标记与文件夹

「标签页」一章的最后是 `FeatureGapSettings.tagsAndFolders`：标记的页面启动时自动载入、打了标记的标签悬浮时自动切换、新建的文件夹默认折叠、新建文件夹的默认图标。四个都存在 `BrowserState` 的可选字段里（`loadsTaggedOnLaunch`、`selectsTaggedOnHover`、`newFoldersStartCollapsed`、`defaultFolderIcon`），没有这些字段的旧会话按原来的行为解码：载入标记的页面、标记的标签停留即切换、新建的文件夹展开、用普通的文件夹图标。

默认图标从设置里自己弹选图面板，和标签样式的前缀一样。设置是附在主窗口上的 sheet，同一个窗口不能再叠一层，所以这里不能复用 `store.iconPicker`。

改完一处设置之后的反馈不在这里：撤销提示和作用范围标签见 [设置改动的反馈](../arc-settings-feedback/SKILL.md)。本文件只管章节、目录和搜索。

## 目录怎么跳

[SettingsOutline](../../source/Sources/ArcReplicaKit/Features/Settings/SettingsOutline.swift) 的每一行是一个按钮，identifier 是 `settings.category.<SettingsCategory>`，右侧写着作用范围的简称。点一行是提出一次跳转，不是选中：`SettingsView.jump(to:)` 记下目标并把计数加一，所以同一章连点两次也都会滚。

滚动目标是标题那一行，不是包着它的 Section。`.id(category)` 写在标题行上，`ScrollViewReader` 的 `scrollTo(_:anchor: .top)` 才找得到。标题行同时带着 `settings.heading.<SettingsCategory>`。跳转包在 `withMotion` 里，开启「减少动态效果」时直接跳。

章节标题用 `.accessibilityElement(children: .combine)` 合成了一个元素，角色由 SwiftUI 决定。按 identifier 找标题时不要限定角色。

## 检查

`RuntimeUIRunner.checkSettingsOutline` 在打开设置的现有检查之后运行。它断言看得见的结果，不断言滚动的实现：

- 目录列出了 `SettingsCategory.all` 里的每一章，按 identifier 找按钮。
- 章节标题的无障碍标签写了作用范围。
- 点「隐私与安全」之后，标题行和这一章的第一个控件都进入 sheet 的可视区域；再点「通用」回到最上面。

新加章节时这几处会自动覆盖它。写这类检查时有两个容易错的地方：

- `accessibilityFrame` 是 AppKit 的屏幕坐标。把 `sheet.contentLayoutRect` 加上 `sheet.frame` 的原点，就是可视区域，只加这一次。多加一次窗口位置，所有元素都会被判成不在屏幕内。
- `control(_:role:)` 需要角色。按 identifier 找不限定角色的元素用 `identified(_:in:)`。
- 分组表单里的开关和带标题的输入框不一定把文字暴露成标签，检查要按 identifier 找；SwiftUI 的 `accessibilityHint` 读回来是 `accessibilityHelp`。两条的写法见 [设置表单里的控件怎么找](../arc-agent-checks/SKILL.md#设置表单里的控件怎么找)。

`RuntimeUIRunner.checkSettingsFeedback` 紧跟在目录检查之后。「标记与文件夹」那一节在这里：「Settings can switch the launch load of marked pages off and on again」、「Settings can switch the hover select of marked tabs off and on again」（关掉后停留 450 ms 不切换）、「A folder made with「新建的文件夹默认折叠」on starts closed」、「Settings offers the default icon for new folders」。其余几项属于撤销和作用范围，见 [设置改动的反馈](../arc-settings-feedback/SKILL.md)。

改了设置页之后要跑哪些命令、为什么必须先构建，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。identifier 的约定见 [Agent 验收](../arc-agent-checks/SKILL.md)。

## 何时停

用户说不要编译或不要打包时，改完章节、目录、开关和检查就停，不运行 `make debug`、`make package`，也不安装。没看过窗口就不要说设置已经好找。
