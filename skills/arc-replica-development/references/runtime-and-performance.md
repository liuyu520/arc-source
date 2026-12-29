# 运行时与性能

用于保存、退出、渲染器生命周期、下载与大工作区优化。实现进度和已有测量见 [OPTIMIZATION](../../../docs/OPTIMIZATION.md)，当前验收及复用历史数据的版本边界见 [optimization-validation.json](../../../analysis/optimization-validation.json)。按本次改动选择用例，不因读取本参考启动个人 Profile 或钥匙串验证。

## 保存与退出

通过 [SessionPersistence.swift](../../../source/Sources/ArcReplicaCore/Persistence/SessionPersistence.swift) 提交不可变 `BrowserState` 快照；它在私有队列中合并更新、复用 `StateRepository` 的原子写、备份、权限和未来版本保护。`BrowserStore.saveNow()` 是异步落盘语义，立即读磁盘的调用方先 await；不能因状态看似未变而跳过外部未来格式检查。

AppKit 延迟退出会进入嵌套事件循环，普通 MainActor Task 不保证在其中继续执行。保留 `prepareForTermination` 的回调与主 RunLoop common/default/modalPanel/eventTracking 投递，诊断任务离开当前 Swift Task 后再请求退出。写入失败取消退出并保留会话；不要在收到退出请求时直接结束进程。

退出先使旧配置请求失效，再通过下载协调器有界等待暂停，最后封存并保存快照。封存后拒绝迟到下载记录回写，避免最终磁盘状态遗漏恢复信息或被过期结果替换。

## 页面、窗口与命令

- UI 与 Store 经 [BrowserSession.swift](../../../source/Sources/ArcReplicaKit/Engine/BrowserSession.swift) 使用页面；WebKit 与 Native 各自实现具体行为。原生适配细节转到[原生运行时](native-runtime.md)。
- [BrowserState+Presentation.swift](../../../source/Sources/ArcReplicaCore/Domain/BrowserState+Presentation.swift) 的 `presentedTabIDs` 统一活动分屏、归档保护和缓存保留。可见成员即使超过暖缓存预算仍全部保留；选择导入分屏时唤醒全部成员。驱逐页面调用 dispose，避免仅从字典删除而遗留观察、delegate 和回调。
- [Little Arc 小窗](../../arc-little-arc/SKILL.md#窗口选中页和网页状态) 在同一普通窗口中维护多个临时页面。切换时复用网页宿主，关闭单页仅释放对应控制器。整窗关闭和退出快照见[关闭、移入和归档](../../arc-little-arc/SKILL.md#关闭移入和归档)。Peek 和其他临时页面仍由各自入口释放，Store.dispose 覆盖所有缓存及临时页面。
- 搜索解析、网页新窗口、Little/Peek 提升沿用来源 Profile；当前 Space 改变不应把页面带入其他网站存储。真实搜索网址仍按导航处理，搜索词才套用来源 Profile 的模板。
- 菜单、命令栏、工具栏和上下文菜单复用 [BrowserCommands.swift](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) 的类型化定义、执行条件与目标。保留原快捷键覆盖及“取消绑定”，上下文操作使用捕获的目标 ID。

## 复刻版：再次打开网址时定位已有标签

先确认目标是 **Arc Replica**。原版 Arc 的搜索框走[原版搜索框辅助程序](original-arc-command-bar.md)，不经过复刻版的 Store。

- **匹配与排序。** 普通新开网址经 `BrowserStore.open` 解析输入，在目的 Profile 内复用 [BrowserState.matchingOpenTab(for:)](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)。HTTP(S) 只统一协议及主机名大小写、默认端口、空路径与 `/`；不要丢弃查询参数或锚点。选当前标签优先，其次是当前空间可见副本中最近使用的一个（含 Profile 共享收藏），最后才是同一 Profile 其他空间最近使用的副本。不关闭旧副本，不把“替换当前页”和显式创建分屏改为普通新开。
- **预览与执行。** 新标签首项和实际打开共用 `BrowserStore.openPlan`。输入变化时同步重置高亮索引。`onSubmit` 从当前输入重新取 `results`，再执行高亮项。输入和回车可能发生在 SwiftUI 两次绘制之间，捕获上一次绘制的结果会选错标签。若完全收不到回车，先核对主窗口是否为 key window，第一响应者是否已变为字段编辑器。[CommandPalette](../../../source/Sources/ArcReplicaKit/Features/CommandBar/CommandPalette.swift) · [BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- **验收。** `make core-checks` 检查多副本优先级。`make debug` 后运行 `python3 tools/validate.py`。沿用跨 Space 的真实窗口用例，在字段编辑器输入现有 URL 后立即向窗口发送 Return，两个事件之间不要插入等待。核对目标 Space、原标签 ID、总数和网页原有的 DOM 标记。换 Profile 后应打开独立标签。涉及右侧分屏时，再核对两个 WebView 在窗口中的位置及实际键盘焦点。[IntegrationRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)

## 侧栏标签关闭按钮

先区分三种现象：行尾没有 `×`，查显示条件；看得见但点不动，查命中区域和拖拽手势；点击后标签仍在，核对执行的是挂起页面还是归档标签。不能仅凭截图的空白断定该标签已经挂起。

- **命令链。** 侧栏的 `×`、右键菜单和 `⌘W` 最终都调用 `BrowserStore.perform(.closeTab, target:)`。`BrowserState.close` 把 Today 标签归档，其余标签置 `suspended`、还原 `pinnedURL` 并清除该标签的选中与分屏状态；对已挂起的标签状态不变，而 `BrowserStore.change` 在状态不变时直接返回、不发布更新，所以界面上不会有任何反应。[BrowserCommands](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) · [BrowserState](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) · [BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- **命中区域。** `tabRow` 的按钮是 `.plain` 样式，只有标签里实际绘制的内容参与命中，`padding` 留出的空白点不到。关闭按钮的标签是 9pt 图标加 `padding(10)`，必须把 `.contentShape(Rectangle())` 写在 `padding` 之后，留白才成为点击区域；要让整块可点，也可以像顶部搜索框那样让标签自带 `.background(...)`。同一文件里「新标签页」行、「新建 Space」「归档与历史」仍是只靠 `padding`、`.frame`、`Spacer` 撑尺寸、没有声明内容形状的写法，改动它们时按这条规则处理。文件夹行、分屏组行和已保留项目走 `entryButton`，标签在 `padding` 之后已经声明了 `.contentShape(Rectangle())`。[SidebarView](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift)
- **显示条件。** 只有 Today 标签或未挂起标签渲染 `×`（`tab.location == .today || !tab.suspended`），固定标签关闭后 `×` 消失，重新选中后恢复。按钮的 `.accessibilityLabel` 带标签标题（`关闭页面：<标题>` / `归档标签：<标题>`），用例按标题定位，不按坐标猜。
- **拖拽与点击。** `.onDrag` 挂在整行时，从 `×` 按下再略微移动，关闭操作可能被当作拖拽。当前做法是只让标签主体发起拖拽，使同一行的 `×` 不参与拖拽，整行仍接收放置。扩大命中区不能替代这个改动。
- **验证现状。** `make debug` 后运行 `make runtime-checks`。在隔离会话中按可访问性标题取 `accessibilityFrame?()`，从按钮留白（`minX + 4`）按下，约 100 ms 后移动 `(2, 1)` 点，再在按钮内松开。相同事件序列在整行可拖拽时两项关闭检查均失败，限制拖拽起点后通过。核对目标 ID：后台固定页挂起，固定项保留，重新选中后 `×` 恢复；后台 Today 标签进入归档，当前页不切换。这是向应用窗口投递事件，不是系统鼠标实点，也不证明挂起行上有按钮。若交付安装版，按[源码安装](source-installation.md)直接验证安装副本并比对指纹。[RuntimeUIRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

**已确认的需求（尚未实现）：** PINNED 标签无论打开还是挂起，右端都应显示 `×`；点一次就把该标签从侧栏移入归档，并且可以恢复。此选择仅针对行尾按钮，不改变 `⌘W`、右键“关闭页面”或收藏格。后续验收应分别使用打开和已挂起的后台固定项：先确认无需悬停即可看见 `×`，再点击并核对只有目标行消失、归档中新增对应记录、当前页未切换；最后从归档实际恢复该标签。现有“挂起后 `×` 消失”的断言验证的是旧行为，不能作为新需求的通过证据。

## 侧栏快捷键与右键复制链接

- **快捷键与右键区分目标。** [BrowserCommands](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) 通过 [AppKit「浏览」菜单](../../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift) 注册 `.pinTodayTab`（`⌘D`），只对当前选中的 Today 标签生效。它和既有 `.pinTab` 共用 `BrowserState.setLocation`，不新建标签，保留 ID、当前网址和选中状态。不要把 Today 限制加到既有 `.pinTab`，也不要让 `⌘D` 重设已固定标签的文件夹或移动 Favorites。
- **复制右键目标，不改变选中页。** [SidebarView.tabMenu](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 由 Today、Pinned 和 Favorites 的标签共用，首项为「复制链接」。启用判断和执行都传入 `target: tab.id`，沿用 `.copyLink` 将完整的 `tab.url` 写入剪贴板，包括路径、查询参数和 `#` 片段；不要改成 `pinnedURL`、显示域名或全局选中页。工具栏同名命令不传目标，仍复制当前页。这里是侧栏标签菜单，不是网页内容的右键菜单。
- **分开验收派发、数据和界面。** 从项目根目录先运行 `make debug`，再运行 `python3 tools/validate_runtime.py`。复用 [RuntimeUIRunner.checkSidebarTabCommands](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)：用 AppKit 键盘事件经主菜单派发 `⌘D`，核对标签 ID、总数、`url` 和 `pinnedURL`，再等待重排后的行出现「取消固定并移到 Today」；不要在状态刚变时读取旧菜单。也要确认 Favorites 未移动、原固定项仍在原文件夹。
- **Markdown 形式单独验证。** 同一菜单第二项是 `.copyMarkdownLink`，格式化在 [MarkdownLink](../../../source/Sources/ArcReplicaCore/Domain/MarkdownLink.swift)。标题转义方括号与反斜杠，网址转义括号、空格改 `%20`；带换行或超过 `maximumBytes` 时 `canPerform` 返回 false，不要退化成不完整链接。模型用例是 `MarkdownLinkChecks`，真实菜单断言是运行报告里的 `The sidebar menu copies a Markdown link whose label and destination both escape`，它复用 `verifyCopy(matching:)` 而非只比较纯网址。
- **后台标签要用不同网址验收。** 在三个分区各用隔离会话的合成标签，从实际命中视图查 `menu(for:)`，执行首项并检查剪贴板与当前选中页；复用 `verifyCopy` 和下文的剪贴板保护规则。验收读取[运行报告](../../../analysis/runtime-ui-checks.json)的对应检查和构建指纹。这能验证原生菜单行为，不等同于实按系统键盘或目视检查菜单弹出样式。

## 侧栏 Tab 标记与行高亮

- Today、Pinned、文件夹内的标签行和 Favorites 收藏格共用 `SidebarView.tabMenu(_:)`。右键「添加 Tag」和「移除 Tag」的可用性判断与执行都传 `target: tab.id`，命令面板的「切换 Tab 标记」沿用当前选中页。用两个网址相同的标签验证：标记后台标签后，当前页和另一行的标记应保持原状。[侧栏菜单](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [命令派发](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift)
- 标记随 `BrowserTab` 保存。通过 `toggleTag(for:)` 写入，界面读 `isTagged`；移除时还原为 `nil`，旧会话缺少该字段也视为未标记。用现有模型用例覆盖保存、挂起和归档恢复。跟随 Arc 时从来源差异比较中排除 `tagged`；重新继承时只按同一标签 ID 和 Profile 接回本地标记。归档和当前标签出现相同 ID 时，以当前标签为准，包括已移除标记的情况。[模型用例](../../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift) · [跟随合并](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationFollow.swift) · [重新继承](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift)
- 选中浅槽、Tag 胶囊和暖色、网址样式底怎么叠，见 [侧栏标签的选中与 Tag](../../arc-sidebar-tab-chrome/SKILL.md)。辅助功能值仍由 `tabAccessibilityValue(_:)` 组合，使挂起的固定项可同时读到「已标记」和「已关闭，仍固定」。[侧栏行与收藏格](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift)
- 启动后自动打开这些网站的规则见[启动后加载打了 Tag 的网站](#启动后加载打了-tag-的网站)。
- 运行 `make core-checks` 验证模型，再用 `make debug` 和 `python3 tools/validate_runtime.py` 验证菜单与窗口。复用 `checkSidebarTabCommands` 和 `setSidebarTag` 从实际行菜单执行操作，同时检查「已标记」和标记胶囊中心的颜色。网址样式仍用 `sidebarAppearance` 取行内留白：列表按钮的辅助功能边框只包住行内内容，取样落在行内留白；收藏格直接取格内留白。将屏幕坐标转到窗口内容视图后再调用 `windowColor`。分别标记多项、移除其中一项，并核对其余标记与当前选中页。[窗口验收](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

## 启动后加载打了 Tag 的网站

哪些页要加载，看有没有 Tag，不看浅槽。胶囊和暖色的样子见 [侧栏标签的选中与 Tag](../../arc-sidebar-tab-chrome/SKILL.md)。正常启动满 1 秒后在后台打开所有这些网站，不要只处理截图里的一行，也不要因此切换正在看的页面。

- **加载谁。** 用 `BrowserState.pagesToPreload()`。开启「保持Active」的标签优先，随后按 Tag 预加载符合 `loadsWhenTagged` 的 http/https 网页。当前 Space 里能看见的在前：文件夹中的固定项、Today 和本 Profile 的收藏。其他 Space 的标记排在后面。已关闭的固定项跳过。队列最多同时加载 3 页，系统压力升高时暂停后续 Tag 请求，压力恢复后继续。已经有页面的不重新加载。空白页、`arc://` 和 `javascript:` 不加载。设置里关掉「标记的页面启动时自动载入」之后，仅有 Tag 的页面和其它固定标签一样点到才载入；`loadsTaggedOnLaunch` 为空或不存在时照旧载入。开关在 `FeatureGapSettings.tagsAndFolders`，见 [标记与文件夹](../../arc-settings-outline/SKILL.md#标记与文件夹)。
- **队列卡住时。** `drainPreloads` 出队时按 ID 重读标签、开关和压力。核对成功、失败、销毁和超时是否都通过 `finishPreload` 释放名额。诊断模式拦截公网时没有导航回调，需走 `preloadFailed`。60 秒超时只停止仍属该会话且未被当前窗格接管的后台加载。
- **不改浏览位置。** 不切换选中页或 Space，也不清除已关闭固定项的 `suspended`。首次完成由 `finishPreload` 释放队列名额并跳过历史记录。预加载后照常由 `retainedTabIDs` 决定回收。回收后标记随标签保留。
- **先挂到工作区窗口，再发起加载。** 正常启动使用 `workspaceWindow`，无头夹具复用隐藏的窗口。把视图挂到内容视图的父层既发不出请求，也会打乱之后的点击。先加到工作区窗口的 `contentView`，给一个非空尺寸，做完 `layoutSubtreeIfNeeded` 再 `load`。内容视图是翻转的，原点在左上角，这块非空矩形正压在收藏格上。窄视口里的竖排按钮和滚动条看起来像收藏格样式坏了，不是网站自动化改了卡片。放到兄弟视图后面不够：SwiftUI 画在 hosting view 自己的层里，外来网页仍盖在上面。每一页都挂在同一位置，只看见最上面的一页。
- **移出可见区域，并拦住布局拉回。** `load` 返回后对每一页调用 `PageSurfaceView.beginBackgroundLoad()`。它清掉透明度、让 `hitTest` 落空、去掉 `autoresizingMask`，并把仍保持非空尺寸的视图放到窗口外面。预加载期间 `frame` 的写入都停在这块窗外矩形上，否则 hosting view 的下一次布局会把它拉回原点。只改透明度盖不住网页自己的层。换上的新网页视图同样清掉。选中后由 `WebPageHost.display` 先调用 `endBackgroundLoad()`，再把视图移进页面宿主。诊断里为了截图像素而挂上的那一块不要隐藏。`restorePageFocus` 只在视图位于 `WebPageHost` 里面时才拿走焦点。源码已改或安装包哈希一致，都不等于窗口里已经看不到这块；对照正在运行的可执行文件路径，见[源码安装](source-installation.md)。
- **再等 1 秒的时机。** 正常启动、重新继承、解决同步冲突、采用云端会话和切换跟随模式时，复用 `BrowserStore.scheduleBackgroundLoads()`。添加或移除 Tag 只更新标记。参数以 `--` 开头且以 `-test` 结尾的诊断进程不自动排期；验收要自己调用这同一个方法。退出或配置作废时取消这次等待。
- **诊断断网仍要打到回环。** `ARC_REPLICA_DISABLE_NETWORK=1` 时，`WebController.load` 拒绝公网，但放行 `arc://`、`localhost`、`127.0.0.1` 和 `::1`。不要改成直接调用 `web.load` 来绕过。复用 `RuntimeUIRunner.checkTaggedPageLoads`，按[页面活动无头验收](../../arc-background-activity/SKILL.md#检查)核对预加载、休眠和回收。

## 侧栏固定项与搜索定位

- **先确认标签状态和操作入口。** 在 `SidebarView.tabRow` 中，只有 `.pinned && suspended` 的标签显示空心标记、辅助功能值「已关闭，仍固定」，悬浮提示里带「右键菜单即可移除固定」。标题、域名和这句说明怎么拼，见 [侧栏悬浮提示](../../arc-sidebar-hover-tip/SKILL.md)。单击仍应重新打开；不要把整行禁用。在右键菜单里，「重新打开」取代对已关闭页面无效的「关闭页面」。「取消固定并移到 Today」保留标签，「移除固定项」则移除该项；两者都不是上述待实现的行尾 `×` 归档需求。
- **验证撤销，不要回滚整份会话。** 阅读 A 时关闭另一个文件夹内的固定标签 B，再右键移除 B，点击「撤销」。沿 `removeSidebarTab` → `undoRemovedPin` 核对 B 的 ID、挂起状态、原文件夹和相邻顺序；A 应始终是选中页。当前提示保留最近一次可撤销的非分屏固定项，不是归档历史。若原文件夹已被删除，恢复到所属 Space 根部，不复建文件夹。
- **把预览与确认分开。** 命令栏和 Type Travel 都用 `searchTabDetail` 显示域名与路径。仅浏览候选时不选中标签、不展开文件夹、不滚动；确认已有标签后才调用 `revealSearchSelection`。结果选对但看不到时，依次检查 PINNED 分区、祖先文件夹、滚动目标 ID（分屏成员对应组行），以及目标是否真的在视口内。用长列表和折叠文件夹复现，不能只断言 `selectedTab` 改变。[命令栏](../../../source/Sources/ArcReplicaKit/Features/CommandBar/CommandPalette.swift) · [侧栏](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [状态与撤销](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- **验证落点而不改变拖放规则。** 同一个 `dropTarget` 驱动两种互斥反馈：标签上沿插入线表示排在它前面，文件夹高亮表示移入。指示线不能占行高或截获事件。目视验收时拖动同一标签，依次经过这两种目标，检查旧指示消失，再分别松手核对顺序或父文件夹；另测取消拖动不移动标签。停在折叠的文件夹上会自动展开，被拖的行会变淡，插入线左端有一个圆点：这三处的画法，以及它们为什么没有自动检查，见 [侧栏文件夹行与层级](../../arc-sidebar-folders/SKILL.md)。
- **原生窗口验收。** 从项目根目录运行 `make debug && make runtime-checks`，在[运行报告](../../../analysis/runtime-ui-checks.json)核对对应检查和构建指纹。复用 [RuntimeUIRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift) 的 `removeClosedPin`：等标签可命中，从实际命中视图向上查 `menu(for:)`，核对菜单项并执行，再点击窗口中的撤销按钮。对滚动，用 `accessibilityHitTest` 核对目标行中心命中了该标签。这些检查能证明菜单行为和视口定位，不能替代系统鼠标右键弹出、悬浮气泡或拖放反馈的目视验收。

## 侧栏键盘走行

- **按键和焦点落在哪里。** 没有搜索词时，`consumeTypeTravel` 先把按键交给 [BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore+SidebarKeys.swift) 的 `consumeSidebarRowKey`：↑↓ 走行，←→ 折叠或走进文件夹，回车打开，空格预览，⌫ 关闭或归档，Esc 放下焦点环。走的是 `SidebarListRow.rows(in:)` 这一份行序，开着「已标记」时也一致。按键表、生效的前提和验收见 [侧栏键盘走行](../../arc-sidebar-keys/SKILL.md)。
- **打开之后键盘留在侧栏。** 焦点环停着时 `focusMountedPage` 不把键盘交给网页。改这里的焦点规则时回归上面的 Type Travel 用例，它同样依赖侧栏是不是键盘目标。

## 文件夹菜单与分屏组

- **规则在领域层。** [BrowserState](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) 的 `renameFolder`、`addFolder(titled:parentID:)`、`folderTree`、`folderTreeIsOpen`、`toggleFolderTree`、`folderContents` 和 `openSplit` 由 `FolderCommandChecks` 覆盖（`make core-checks`）。`openSplit` 是运行时新建分屏组的唯一入口：两个标签用普通分屏，三个以上建一个 `arcID` 为空的本地分屏组。在它之前分屏组只能从 Arc 导入。
- **界面怎么接。** 菜单项、点击、在文件夹里新建标签页、删除确认框、拖放反馈和窗口里的验收见 [侧栏文件夹行与层级](../../arc-sidebar-folders/SKILL.md)。

## 侧栏滚动条默认在底部

左侧固定项、Today 和「新标签页」共用一张 AppKit 表格。表格只为可见行创建 SwiftUI 控件，文件夹、标签、右键菜单和拖放仍使用侧栏的同一套实现。[侧栏列表](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarList.swift) · [行与菜单](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift)

- 第一次显示某个 Space 时，列表从底部开始。切走时记录底部状态或当前纵向偏移，返回时按新内容高度恢复。隐藏再打开整个侧栏或重启应用会重建这些记录。
- 当前 Space 和最近访问的两个 Space 可以复用表格。更早的 Space 也保留偏移。新增标签或展开文件夹前先读取原位置，原来停在底部就继续跟随底部。用户停在中间时保留原位置。搜索确认后按条目 ID 将目标滚进视口。
- **开合文件夹时停靠位置不变。** 文件夹展开或折叠走表格的行动画，期间列表的高度一直在变。`SidebarScrollView.settling` 让 `pending` 的目标保留到动画结束，表格每变一次高就重新贴一次：原来停在底部还停在底部，原来停在哪个偏移还停在那个偏移。只有文件夹开合才动画，关闭标签、移除固定项这些变化仍整表重载。规则见 [开合的动画](../../arc-sidebar-folders/SKILL.md#开合的动画)，检查是 `Opening a folder slides its rows in and the list stays where it was`。选中的那一块底放在裁剪视图里、表格下面，跟着内容滚动，见 [选中底是列表共用的一块](../../arc-sidebar-tab-chrome/SKILL.md#选中底是列表共用的一块)。
- 运行 `make window-ui-checks`。检查重建侧栏、首次访问另一个 Space、返回手动滚动过的 Space、再次重建，以及内容变长后的落点。验收读取左侧当前可见滚动视图的实际原点，并验证屏幕上按钮的命中区域。切换两次侧栏显隐时须等待旧表格移出窗口。[窗口验收](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift) · [源码安装](source-installation.md)

## IP 地址与端口显示

地址栏和标签搜索从当前标签的 `BrowserTab.displayHost` 取值。Peek 优先取当前页面的 URL，页面尚未提供地址时取预览请求的 URL。这些入口共用 `URL.displayHost`。新增紧凑地址标签时复用这个属性。复制、编辑和导航使用完整网址。[格式化实现](../../../source/Sources/ArcReplicaCore/Navigation/URLComponents+TabAddress.swift) · [Peek 预览](../../../source/Sources/ArcReplicaKit/Features/Peek/PeekOverlay.swift)

- **端口判定。** 用 `IPv4Address` 和 `IPv6Address` 判断解析出的主机。网址写明端口时，`192.0.2.10:443` 保留显式默认端口，IPv6 显示为 `[2001:db8::1]:8443`。省略端口的 IP 只显示主机。数字开头的域名如 `192.0.2.10.example.test:8443` 只显示域名。核心用例还覆盖带用户信息、路径和查询的输入。[核心检查](../../../source/Tests/ArcReplicaCoreTests/main.swift)
- **验证实际窗口。** 改动应用后运行 `make build`，再运行 `python3 tools/validate.py --workspace --scenario command-bar`。夹具在本机随机端口加载页面，用例核对地址栏按钮的值是否包含该端口。定位按钮用标签「地址栏」，读取显示文本用 `accessibilityValue`。SwiftUI 的按钮节点可能提供这个方法却无法转成 `NSAccessibilityProtocol`，沿用现有用例里的动态读取方式。[窗口检查](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

## 工具栏按钮与地址栏复制

工具栏在 [BrowserToolbar.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift)。地址栏与其右侧的「复制」「编辑」同处一个 `HStack(spacing: 4)`，两侧各留 `Spacer(minLength: 2)`。两个按钮均取所选标签的完整 `tab.url`，包括路径、查询和锚点。

- **复用命令，不另建复制路径。** 按钮执行 `store.perform(.copyLink)`，用 `store.canPerform(.copyLink)` 决定禁用（没有所选标签时禁用），悬浮提示取 `store.commandHelp(.copyLink)`，`accessibilityLabel` 取 `BrowserCommands.definition(.copyLink).title`，即「复制链接」。「…」菜单里的同名项走同一条命令，剪贴板只在 `BrowserStore.perform` 的 `.copyLink` 分支写入。[BrowserCommands.swift](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) 新增工具栏按钮沿用这四个调用；可访问性标签必须等于命令标题，用例按标题和 `.button` 角色定位。
- **命中区域。** 工具栏按钮整体是 `.plain` 样式，规则同[侧栏标签关闭按钮](#侧栏标签关闭按钮)：`.contentShape(Rectangle())` 要写在 `padding` 之后，留白才是点击区域；`.fixedSize()` 让按钮保持完整文字宽度。
- **多行编辑与提交。** `.editAddress` 用完整网址预填 `TextEditor`，回车在草稿中插入换行，取消或切换标签即丢弃草稿。「前往」的启用状态、鼠标点击和 `⌘↩` 共用 `editedURL`。它用 `query.components(separatedBy: .newlines).joined()` 从草稿计算网址，各行之间不补空格，保留已有的百分号编码。经 `InputResolver.parse` 确认为导航地址后，提交时核对标签 ID，再调用 `store.open(url.absoluteString, replace: true)`。[命令栏](../../../source/Sources/ArcReplicaKit/Features/CommandBar/CommandPalette.swift)
- **验证「前往」。** 运行 `make build` 后执行 `python3 tools/validate.py --workspace --scenario address-editor`。用例在网址路径和查询参数内混入 CRLF、连续 LF、CR 和 Unicode 行分隔符，实际点击「前往」，核对 WebKit 最终网址、当前标签和另一分屏的标签 ID。另用普通回车和 `⌘↩` 验证草稿换行和键盘提交。若报告在前置搜索页超时且显示 `loading: true`，先确认是否已运行到点击断言。可在临时测试页面关闭音频预加载重跑，并记录该测试条件。[工作区验收](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)
- **地址行只占一行。** 固定槽造成的空带、跟着移动的浮层，以及不要误收的留白，见[地址栏下面的空带](#地址栏下面的空带)。
- **工具栏布局验收。** `python3 tools/validate_runtime.py` 的 `checkToolbarAddresses` 用合成标签核对三个按钮垂直居中、相邻间距在 0–8 pt，并向复制按钮投递鼠标事件核对剪贴板。[工具栏验收](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)
- **剪贴板是用户数据。** 用例在点击前把系统剪贴板的各项及其类型数据读入内存，核对 `changeCount` 已变化且字符串等于完整网址后写回；原内容不得进入日志、报告或夹具。点击到写回之间用户若复制了别的内容，会被写回的内容覆盖，所以这类用例只放在自动验收里，不并行运行。
- **当前网址二维码。** 见[当前网址二维码](#当前网址二维码)。
- **后退、前进和重新载入的长按。** 短按仍是原来的命令。按住、右键和按住 Control 的菜单见 [导航按钮长按](../../arc-navigation-hold/SKILL.md)。
- **工具栏分屏按钮的确认提示。** 右上角分屏按钮不直接 `store.perform(.split)`，先经 `confirmSplit()` 弹 `NSAlert`（沿用[侧栏删除 Space](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 的确认模式），确认后才执行。按 `store.state.secondaryTabID != nil` 区分开/关两个文案（「开启分屏？」/「关闭分屏？」），按钮为「开启|关闭 / 取消」。确认只加在工具栏入口；命令面板、快捷键和 `splitWithTab` 仍直达 `.split`，不需要逐个弹窗。新增会弹窗的按钮沿用这一分层：视图层拦截确认，命令链保持幂等。资料库设置里会删登录或浏览数据的按钮另见[资料库设置里的删除确认](#资料库设置里的删除确认)：那里取消是默认按钮，而且不能用 SwiftUI `.alert`。
- **尚未确认。** 需求附带参考图，本次只按文字要求实现并验证了位置和行为，按钮外观（文字还是图标、尺寸、颜色）没有与图片比对。能读取图片后先比对，再更新本条。这条只指地址栏「复制」按钮，不指网址二维码。

## 地址栏下面的空带

主窗口是透明标题栏，红绿灯和地址行在同一条带里，网页从这一行下面开始。两者之间的主题色空带，多半是把「标题栏高度再加一行控件」写成了固定槽：工具栏曾经 `.frame(height: 54)`，内容垂直居中，下半截就是空白。截图里的标注框只用来定位，不要把框的线宽算进间距。

- **行高跟控件走。** 用 [ReplicaTheme](../../../source/Sources/ArcReplicaDesign/Theme/ReplicaTheme.swift) 的 `toolbarTopInset`、`toolbarRowMinimum`、`toolbarBottomGap`。[WorkspaceView](../../../source/Sources/ArcReplicaKit/Features/Workspace/WorkspaceView.swift) 不要再写死行高。`toolbarRowMinimum` 只在控件短于红绿灯带时把行撑高，避免网页滑进标题栏。地址胶囊和「复制」「编辑」的垂直内边距按这一行收着；`.contentShape(Rectangle())` 仍写在 `padding` 之后。
- **挂在地址行下的浮层跟着行走。** 当前网址二维码用 `popoverBelowToolbar`。命令面板的顶距不是这条槽，不要为了空带去改它。
- **贴着网页顶的浮层要让开站点顶栏。** 收紧地址行后，页内查找若仍只离内容顶 14 pt，会盖住网站自己的顶栏。查找栏和登录候选共用 `pageTopFloatInset`，只下移这一类右上角条。不要为此给网页加内边距，也不要把二维码改到这条槽上。
- **同类空带才一起收。** 先看是不是「固定槽比控件高，多出来的半截露在控件和内容之间」。页面右侧和底部的卡片边距、侧栏标题让开红绿灯的顶部留白，都不是这截，不要收成 0。网页里面滚不到顶，见[页面边缘被裁切](webkit-navigation.md#页面边缘被裁切)。
- **布局验收不变。** `checkToolbarAddresses` 仍核对地址、「复制」、「编辑」垂直居中，相邻间距 0–8 pt。

## 资料库设置里的删除确认

资料库是主窗口上的 sheet，设置页是其中的 `Form`。挂在 `DisclosureGroup` 或 Section 上的 SwiftUI `.alert` 不会出现，点击就像没有确认。会删掉登录 Cookie 或浏览数据的按钮在视图里调用 `NSAlert.runModal()`。`clearLoginSite` 和 `clearBrowsingData` 保持直接删除；诊断、菜单和验收不要再包一层确认。

- **谁要确认。** 「清除本站登录…」要确认。「停止续期」只把站点移出名单，不删 Cookie，不确认。设置里的「清除所选数据」要确认，并且只清勾选的项。菜单「清除浏览数据…」仍走 `confirmClearBrowsingData()`，总是清历史、Cookie 和缓存，不读设置页的勾选。分屏和删除 Space 的动作按钮在前，不要照搬到这里。
- **取消是默认按钮。** 先加入「取消」，再加入「清除」。只有 `.alertSecondButtonReturn` 才删除，回车等于取消。
- **文案等于这一下会删的范围。** 清除登录 Cookie 时，点名设置里正在编辑的 Profile（不是当前 Space 的 Profile）、主机，以及点击当时的「含子域」：开着写该主机及其子域，关着写只删这个主机、子域保留。不把站点移出续期名单，不注销服务器会话，其他 Profile 不动。清除浏览数据时，点名当前 Space 的 Profile，只列出勾选的历史、Cookie 或缓存，并写明未勾选的会保留。
- **自动化不要等 press 返回。** `clearBrowsingDataInSettings` 在按下「清除所选数据」之前，把重复 `Timer` 加进 `.common`、`.modalPanel` 和 `.eventTracking`。定时器在 `NSApp.modalWindow` 里按下「清除」。若等这次 `accessibilityPerformPress` 返回再去点确认，模态循环不会结束。该调用可能返回 `false`，以清除后的提示或数据为准。定时器挂法与 `pressQuitChoice` 相同。

## 右上角页面菜单

右上角「…」由原生 `PageMenuButton` 弹出，带按钮图标 `BrowserSymbol.more` 和辅助功能标签「页面菜单」。鼠标按下和辅助功能激活共用 `showPageMenu`。扩充菜单时，先在命令面板、侧栏和应用主菜单中查找已有的 `BrowserCommandID`。[工具栏实现](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) · [命令定义](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift)

- **决定放在哪一层。** 在 `menuNeedsUpdate` 中通过现有的 `add` 加入命令。常用的查找、静音可在顶层直接点选，刷新、缩放、截图和打印归入「页面工具」。只在有选中标签时加入页面操作。新建、恢复最近归档、历史、下载和设置在起始页也可访问，各项是否启用交给 `store.canPerform`。
- **复用命令的显示和执行逻辑。** 链接组和标签位置操作分别沿用 `BrowserCommands.linkCommands` 和 `locationCommands(for:)`。`BrowserCommandDefinition.menuItem` 从当前状态生成标题和有效快捷键，包括用户改键和取消绑定。按 `item.browserCommand` 识别命令并调用 `store.perform`，这样调整文案、分组或顺序都能命中原操作。应用主菜单另有调用方从 `representedObject` 读取命令 ID 字符串。[侧栏右键](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [应用主菜单](../../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift)
- **行的样式。** 见[功能行与普通行](#功能行与普通行)。
- **明确操作哪个标签。** 页面命令用 `add(..., for: tab)` 把弹出时的标签 UUID 存入菜单项的 `representedObject`。`runCommand` 在执行前核对当前选中项，避免菜单打开期间切换 Space 或分屏焦点后误关、误改另一个页面。全局命令省略标签参数。侧栏右键则以右键命中的标签为目标，包括后台标签。
- **分屏方向跟随当前布局。** 页面菜单走 `.toggleSplitOrientation`。活动导入分屏组切换组内的 `horizontal`，普通分屏切换 `splitVertical`。只有一页时标题提示「下次分屏」，方向修改应保留现有窗格和焦点。相邻分屏按钮的开启或关闭操作走 `confirmSplit()`。[分屏状态](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)
- **从鼠标入口验收。** 构建后运行 `python3 tools/validate_runtime.py`。复用 `openPageMenu(in:)` 找到原生按钮，将中心点转换到窗口坐标并投递鼠标事件。它监听该菜单的 `NSMenu.didBeginTrackingNotification`，在菜单跟踪循环中取消跟踪并返回已打开的菜单。普通行再用 `activate(_:in:)` 执行可用项；这个调用发生在跟踪结束之后，碰不到自定义视图。芯片行不要用它代替点击，见[功能行与普通行](#功能行与普通行)。按改动选择用例，例如切换分屏焦点后执行旧菜单的关闭命令、起始页恢复归档、重新打开菜单查看静音标题或查找快捷键。涉及应用主菜单时，可再运行 `python3 tools/validate.py --workspace`。[窗口回归](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift) · [工作区回归](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

## 功能行与普通行

会打开自己的面板，或把标签移回 Today 的命令，不要画成和复制、查找、静音一样的系统行。标记在 `BrowserCommandDefinition.featuredMenu`。目前是 `.pageQR`、`.websiteAutomation`、`.todayTab`、`.changeTabIcon`、`.adjustTabVolume`。`.todayTab` 的三种标题（「移到 Today」「取消固定并移到 Today」「取消收藏并移到 Today」）共用这一项。

- **页面菜单只给这些行换样式。** [PageMenuButton](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) 调用 `menuItem(..., featured: command.featuredMenu)`。为真时挂 [FeaturedMenuRow](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift)：浅强调底、该命令自己的 SF Symbol、中等字重；悬停是圆角色块，不是通栏系统高亮。禁用时仍保留这个视图，例如超长网址的二维码。`item.title` 和 `browserCommand` 保持不变。
- **芯片行要点自己转发点击。** 带 `view` 的菜单项会收到鼠标事件，但 AppKit 不再发送该项的 action。`FeaturedMenuRow` 在 `mouseUp` 里确认仍启用且指针还在行内，先 `cancelTracking` 再 `performActionForItem`。先结束跟踪，避免系统再执行一次；网址二维码第二次会把卡片关掉，看起来像没点到。普通行没有自定义视图，不要给它们加这层转发。
- **普通行不要挂自定义视图。** 复制链接、复制为 Markdown、查找、静音、收藏、固定、分屏方向、页面工具及其子项、新建、关闭、恢复、历史、下载和设置仍是系统 `NSMenuItem`。
- **菜单栏不要传 `featured`。** [应用主菜单](../../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift) 继续调用不带该参数的 `menuItem`。`.adjustTabVolume` 出现在「浏览」里时也是系统行。
- **侧栏用图标，不复制芯片视图。** [SidebarView.command](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) 在 `featuredMenu` 时用带强调色符号的 `Label`，否则纯文字。「移到 Space」和「移到文件夹」同样用 `Label`。复制、重命名、标记、静音和收藏仍是纯文字。
- **新增同类命令时只加标记。** 会打开独立面板，或把标签移出当前分区的命令，在定义上设 `featured: true`。放进页面菜单现有的 `add` 就会带上芯片。不要另做一套颜色或第二种菜单项视图。收藏和固定不是这一种，不要标。网页右键里哪些行挂同一块芯片，见 [网页右键的功能行](../../arc-web-context-menu/SKILL.md)。
- **验收沿用窗口回归里已有的断言。** 侧栏功能行有图标、普通行没有；超长网址的二维码项禁用且视图是 `FeaturedMenuRow`，同一菜单里复制链接没有视图、网站自动化是 `FeaturedMenuRow`；固定标签的「取消固定并移到 Today」是芯片，「添加到 Favorites」不是；收藏的「取消收藏并移到 Today」是芯片。网站自动化、选中标签的二维码，以及收藏项移回 Today，都走 `RuntimeUIRunner.clickFeatured`：菜单仍在跟踪时对这块视图调用 `mouseUp`。不要只调用 `performActionForItem`，也不要再写一个点击器。侧栏右键没有这块视图，继续对菜单项执行动作。不要为样式另起 XCTest。

## 网站自动化

从右上角页面菜单扩展填写、点击、等待动作，或排查重访时重复提交，见[网站自动化步骤编排](website-automation.md)。

## 当前网址二维码

「网址二维码」复用 `.pageQR`。从[右上角页面菜单](#右上角页面菜单)或侧栏右键进入时取菜单对应的标签，也可在命令面板输入「二维码」调用。

- **编码当时的完整网址。** 用目标标签的 `tab.url`，保留路径、查询和 `#` 片段。不要换成 `pinnedURL`、只剩主机名，或当时选中的另一个标签。对同一个网址再执行一次会关掉卡片；其他命令会清掉 `pageQR`。空网址，或 UTF-8 长过 `PageQRCode.maximumBytes`（2331，中等纠错下的一个码），保持禁用。
- **生成和解码用系统滤镜。** [PageQRCode.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/PageQRCode.swift) 用 `CIQRCodeGenerator`，纠错级别 `M`，按整数倍放大，避免模块被插值糊掉。验收必须用 `CIDetector` 解回原文，不能只断言图片非空。卡片是右上角圆角白底（宽 208、圆角 14）。点外面或「关闭网址二维码」关闭。卡片打开时 Type Travel 不要吃掉按键。
- **窗口验收。** `RuntimeUIRunner.checkPageQR` 分别从页面菜单和侧栏右键执行命令，核对解码出的完整网址属于各自的目标标签，并检查超长网址对应的菜单项已禁用。[二维码回归](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

## 标签静音与播放指示

- **两个状态，两条来源。** 是否在响由 WebKit 的私有键 `_isPlayingAudio` 提供，[WebController](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 用字符串键手动 KVO 订阅（Swift 点语法无法访问私有选择器），再把结果经 `onAudioChanged` 汇入 [BrowserStore.playingTabIDs](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)。是否静音是 `BrowserTab.muted` 的持久偏好，右键和命令面板走 `.muteTab` → `setMuted`。不要把播放状态写进 `BrowserState`：重启后没有页面在响，写盘只会留下错误指示。
- **核对原生调用和页面脚本。** 本机 `_setPageMuted:` 的类型编码为 `v24@0:8Q16`，参数是无符号整数位掩码。WebController 在运行时核对参数类型，以整数位掩码调用该选择器。DOM 镜像使用页面世界的 `__arcReplicaSetMuted`，以便 `evaluateJavaScript` 能调用。检查默认同步、解除静音和动态插入媒体时，按[媒体回归用例](../../arc-feature-gaps/references/regression-review.md#标签静音与音量)核对网站原值。
- **验收看真实媒体。** `tools/validate.py` 的夹具页带 `/tone.wav` 和按钮，集成检查断言 `A page that starts audio marks its tab as playing`、`Muting a tab mirrors onto the page's media elements`、`Mute is stored on the tab`、`Unmuting clears the media element flag`。同一夹具还检查网站自设的静音和音量、后来插入的媒体，以及撤销覆盖后的逐元素恢复。换系统后重跑这些断言。
- **会话级用例不要读个人数据。** 模型层用例在 `ArcReplicaCoreTests/MuteChecks.swift`，覆盖新旧会话解码；它不启动 App，也不碰钥匙串。

## 下载、历史与网站图标

- [DownloadCoordinator.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/DownloadCoordinator.swift) 持有任务，寿命独立于来源标签。恢复和重试使用记录的 Profile，恢复数据仅写私有会话；重试沿用普通导航以携带第一方 Cookie。每次传输的 token 排除同一记录旧任务的迟到进度。扩展用例时验证真实流式下载、关标签后继续、暂停/重启续传和实际退出。
- 历史保留上限、检索和显示按 Profile 隔离，复用 [HistorySearchIndex.swift](../../../source/Sources/ArcReplicaCore/Domain/HistorySearchIndex.swift) 与现有分页。新增持久字段保持可选，旧会话继续可读；重新继承配置保留独立历史和下载。

### 侧栏网站图标

- **页面有图标，标签仍显示地球。** 从当前 `WebController` 的 `PageFaviconLoader` 查起。它探测 WebKit 的 `_setIconLoadingDelegate:`，让页面自己的网络环境解析并加载候选，支持相对路径和跨域资源。依次考虑页面声明的图标、alternate、隐式 `/favicon.ico` 和 touch icon。带 `media` 的候选先匹配条件，解码失败继续尝试，迟到的高优先级候选可以替换备用图标。复用 `IconImage.thumbnailPNG` 解码 SVG 等格式；私密页、临时页与禁网模式跳过采集。[PageFaviconLoader.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/PageFaviconLoader.swift)
- **导航后仍显示旧图标，或同站页面串图。** 异步解码返回后核对文档 URL 和控制器归属。读写两端共用 `faviconScope`，普通页面按 Profile 隔离，需要隔离网站数据的 Space 使用对应数据存储的标识。`FaviconRepository` 分开保存去掉片段的精确页面图标和同源备用图标，兼容旧缓存与独立 Chromium 副本。写入有变化才通过 `faviconUpdates` 通知受影响的行重新读取。[FaviconRepository.swift](../../../source/Sources/ArcReplicaCore/Persistence/FaviconRepository.swift) · [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- **同一标签在不同入口显示不一致。** Today、Pinned、Favorites、图标选择器的网站图标预览和归档共用 `TabGlyph`。标签上显式设置的图标或 emoji 优先；查网站图标时先用当前 URL，再用固定 URL。原 Arc 归档项还可按条目 ID 读取旧图标。[TabGlyph.swift](../../../source/Sources/ArcReplicaKit/UI/Components/TabGlyph.swift)
- **验证侧栏实际画出的图标。** 构建后运行 `python3 tools/validate.py`。本地 HTTP 夹具的第一页面提供损坏候选和跨域 SVG，检查标签行显示 SVG 的颜色；在同一标签点击链接后，第二页面省略图标声明，检查该行换成根目录 ICO 的颜色。持久化、片段 URL、端口与 Profile 隔离用 `make core-checks` 验证。若问题只在安装版复现，按[源码安装](source-installation.md#直接验证安装后的应用)指定实际应用包。[集成检查](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift) · [缓存用例](../../../source/Tests/ArcReplicaCoreTests/FaviconChecks.swift)

## 离开前台后的网页与 GPU

别的应用在前台、窗口被挡住或最小化时，网页进程和 GPU 仍持续占 CPU，或后台页面把压缩内存解压回来。规则在 [离开前台后的网页与 GPU](../../../skills/arc-background-activity/SKILL.md)。不要在这里再写一套按网址或 PID 的例外。

## 索引、测量与检查选择

ID、侧栏和历史索引是内存派生状态；沿用现有索引及 Store 失效机制，不写入 Codable 会话或改变原身份。重复页面元数据不产生无意义更新，导航控件直接观察对应页面，缩小 Store 发布变化影响的范围。

[ArcPerformanceTool.swift](../../../source/Sources/ArcPerformanceTool/ArcPerformanceTool.swift) 测量合成模型。比较基线时核对数据集和结果校验和，分别记录含索引构建的冷查询与缓存查询；这些数据不证明实际网页延迟、启动速度或渲染内存改善。复用旧测量时保留其版本、指纹及未重测说明，不移植成当前版本的新结果。

窗口/分屏/命令用 `make runtime-checks`，下载与真实退出用 `make download-checks`，合成规模用 `make performance-checks`；领域变化配合 `make core-checks`。完整检查入口见[分析与验收](analysis-and-delivery.md)，按变化范围复用，不另建调度框架。

### 大工作区性能对照

按用户操作选计时终点。同一改动可以让历史扫描更快，也可以让网页更晚收到输入。下表中的窗口命令从项目根目录运行，`--tabs-per-space 500` 在两个 Space 共创建 1,000 个标签，可按要复现的规模调整。

| 要回答的问题 | 复用入口和判据 |
| --- | --- |
| 标签量增加后，访问排序和回收判断各耗时多久 | `make performance-checks` 的 `datasets` 按标签数分别记录 `visit_index_build` 和复用索引的 `trim_50_pages`。在相同数据规模和构建模式下对比 `median_ms`、`p95_ms`。后者只测 50 个候选页的保留计算，实际 WebKit 进程释放需另行采样。 |
| 大批量删除 Space 或保存会话快了多少 | 用 `make performance-checks` 分开看内存删除与包含校验、写盘和备份的删除。改动批处理时按原顺序核对 Today 归档、收藏归属、分屏接管和重开后的会话。写盘测试另核对备份能读回删除前的数据。[模型基准与案例](../../../docs/OPTIMIZATION.md#2026-12-07-大工作区搜索和会话保存) |
| 历史检索慢在建索引还是继续输入 | 同一模型基准分别测首次稀有命中、重复命中与未命中、逐字收窄和常见前缀。只复用已经扫描完整的候选行，每次查询重新应用当前 Profile 的排除网址、去重与条数限制。达到上限提前返回的结果可能漏掉后续匹配。[历史索引](../../../source/Sources/ArcReplicaCore/Domain/HistorySearchIndex.swift) |
| 用户输入后何时能操作候选 | 用 `python3 tools/validate.py --ui-latency --tabs-per-space 500`。读 `input_to_candidate`，终点是窗口辅助功能树中可找到目标按钮。诊断时另测候选生成，对照原生编辑器返回时刻 `insert_returned`、最后一次查询开始时刻 `last_lookup_started` 和查询累计耗时 `lookup_total`。前两项是从输入开始算的时间戳，最后一项是多次查询耗时之和，三者不能相加。[计时实现](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Latency.swift) |
| 命令栏改动是否影响直接切页 | 用 `python3 tools/validate.py --page-input-latency --tabs-per-space 500` 跳过命令栏，按目标网页的可信输入事件计时。与上一组关闭命令栏后切 Space 的结果并列看，分别保留首次打开和切回的样本。 |

优化搜索文本处理时，沿用 `HistorySearchIndex` 的区域设置和 Foundation 大小写、重音折叠规则。ASCII 快速路径需要同时满足文本为 ASCII 和当前地区的字母折叠相容。用相同网址分别搭配英文、中文及混合标题复测，并逐项比较有序结果。土耳其语的 I/İ/ı、组合重音、跨 Profile 同网址和排除已打开网址都能暴露只比较命中数会漏掉的问题。[既有历史检查](../../../source/Tests/ArcReplicaCoreTests/HistoryChecks.swift)

做新旧版成对对照时，先留存基线 Release 测试副本。可复用 `FixtureServer`、`latency-seed` 和 `run_app_check`，每个进程从同一份合成会话字节恢复到独立目录。让两个签名包的测试副本轮流使用同一临时应用路径，保持启动方式相同，按 AB、BA 交替先后。记录可执行文件 SHA-256、每版样本数、中位数和 P95。比较各对的后续操作时，先取各进程内的中位数。运行器按最近秩计算 P95，少于 20 个样本时它就是该组最大值。[夹具与统计](../../../tools/validate.py)

若某项实验加快候选显示，却在成对测试中反复拖慢切页，可单独撤回该改动，保留能独立验证的索引优化。用最终签名包重跑受影响的窗口路径和功能回归，注明仍慢的操作，实验包的数据按各自指纹留存。[命令栏浮层取舍实例](../../../docs/OPTIMIZATION.md#2026-12-07-命令栏首次检索和切页复测)

### Space 切换与命令栏延迟

源码有改动时先运行 `make build`，再运行 `make ui-latency-checks`。在同一台机器、相同工作区规模和构建配置下，对照 `analysis/workspace-latency.json` 的首次与后续操作样本数、中位数和 P95。首次 ⌘T 变慢时，同时看 `command_to_editor` 和 `launch_to_editor`。要判断夹具是否更早发出快捷键，按同一 `launch` 配对，用首次 `launch_to_editor` 减去首次 `command_to_editor`，再汇总各进程的差值。[基准入口](../../../tools/validate.py)

Space 计时从向窗口投递点击开始，到目标网页收到原生方向键结束。按每条观测的时间顺序读取 `milestones_ms`：`mouse_down_received`（AppKit 收到按下事件）、`selection_published`（Store 发布选中状态）、`space_selected`（主线程轮询观察到变化）、`document_focused`（已加载的目标网页获焦），最后是样本总耗时 `ms`。逐条计算相邻时间差，再按首次或后续操作汇总。若主要等待出现在状态发布后，可预先定位两个 Space 按钮，在隔离工作区内反复切换，对该测试进程单独采样。检查主线程调用栈中的 SwiftUI 布局和辅助功能焦点更新，同一栈可同时包含两者。[计时实现](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Latency.swift) · [实测对照](../../../analysis/workspace-latency-comparison.md)

用 `python3 tools/validate.py --page-input-latency` 验收网页文本输入，加上 `--foreground` 可通过 macOS Launch Services 打开应用包。两种入口都从相同会话测启动到首页输入、启动后立即点击另一个 Space 并输入，以及连续往返。计时采用目标网页可信 `input` 事件的时间戳，回读字段值并核对上次输入的文字。

长侧栏按需创建行时，沿用条目 ID、排序和各 Space 的滚动位置。运行 `make window-ui-checks`，从列表底部搜索屏外折叠文件夹中的标签，确认文件夹展开、目标被选中且滚入可点击区域。优化命令栏时沿用候选排序、去重及现有显示上限，结果填满即可停止计算后续候选。[侧栏布局](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [窗口用例](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift) · [命令栏](../../../source/Sources/ArcReplicaKit/Features/CommandBar/CommandPalette.swift)

### 侧栏切换标签与首字归属

从项目根目录运行下列命令。默认夹具在两个 Space 放入共 100 个标签，在同一 Space 的两个 Today 标签之间实际点击。首次打开与切回已打开页分别统计。

| 想确认的行为 | 命令 |
| --- | --- |
| 点击后等目标页获焦再打字，从点击计时到网页收到文字 | `python3 tools/validate.py --sidebar-tab-latency --foreground` |
| 切回已打开页时，鼠标抬起后立刻打的首字交给了哪一页 | `python3 tools/validate.py --sidebar-tab-latency --foreground --immediate-input` |
| 共 1,000 个标签时，首次打开和切回的耗时 | `python3 tools/validate.py --sidebar-tab-latency --foreground --tabs-per-space 500` |

怀疑首字串页时，沿用 AppKit 鼠标事件和原生按键。立即输入模式在切回时先投递按键，再检查选中状态、URL 和窗口焦点。核对目标文档可信 `input` 事件及字段的累计文字；若失败，同时记录两页的输入事件，即可看出首字是落入旧页还是没有送达。改动共用选择入口时，另用固定标签、已挂起的固定标签和收藏格走相同操作。上表命令默认覆盖 Today。[输入夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Latency.swift)

Today、Pinned、Favorites 都经过 `BrowserStore.select`。WebKit 单页窗口在状态提交时就把目标挂进已经在屏幕上的 `WebPageHost`，不等 SwiftUI 下一次更新。切 Space、打开标签、关闭或归档当前页、从归档恢复，都走这同一处。状态变更前先记住宿主：变更里的缓存回收可能把旧网页从宿主拆掉，拆完再找就只剩一块主题色。`display` 在视图已经是子视图时仍要结束预加载停放、铺满宿主并重新决定隐藏；只因 `superview` 相同就返回，会把藏起的网页或停在窗口外的预加载留在原地。切页后下半截被空蒙层挡住，或停放页盖住当前页，见 [切页蒙层](../../arc-tab-switch-mask/SKILL.md)，不要在这里再写一套停放规则。视图进窗口之前发出的加载会被 WebKit 丢掉，进窗口后按原网址补一次。分屏和 ArcCore 仍走各自的挂载。若慢在侧栏布局，先检查 `sameTabPositions` 和 `sidebarRevision` 的失效条件。标题、最近使用时间和播放状态可刷新可见行，移动、重排和分组变化才需要重新核对行序。[选择入口](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) · [网页容器](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) · [侧栏索引](../../../source/Sources/ArcReplicaCore/Domain/BrowserSidebarIndex.swift) · [行刷新](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarList.swift)

比较挑战初版、本轮前和当前版时，固定会话、启动方式和应用所在磁盘，交错运行并保存构建指纹。按首次打开、切回分别报告样本数、中位数、P95，另报立即输入的命中次数。代码量沿用同一文件范围，同时给出本轮和累计变化。若外置盘启动即点 Space 偶发漏掉首击，在复现路径保留首轮失败，核对按钮命中、窗口是否激活及最后选中的 Space，再与同盘旧版对照。历史实测和登录保护范围见[对照说明](../../../docs/OPTIMIZATION.md#左侧标签切换与首字归属)与[逐次记录](../../../analysis/sidebar-tab-input-2026-12-04.json)。
