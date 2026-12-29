# 本地 WebExtension：安装、兼容与验收

适用于 Arc Replica 的 WebKit 模式（macOS 15.4+）。切换到目标 Profile，打开工具栏拼图图标 **扩展 → 安装本地扩展…**，选择含根级 `manifest.json` 的目录、`manifest.json` 本身、ZIP 或 CRX；核对权限后确认。「管理扩展…」用于启用、停用和移除。行尾图钉把扩展固定到地址栏右侧；详见下文「固定到地址栏」。详见 [README](../../../README.md#安装本地浏览器扩展)。

## 复用现有实现，按症状定位

| 症状 | 优先检查 |
| --- | --- |
| 拼图入口不见 | 核对正在运行的 app bundle、系统版本及浏览器引擎；构建产物不等于 `/Applications` 已更新。入口在 [BrowserToolbar.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift)，安装和权限界面在 [WebExtensionsButton.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/WebExtensionsButton.swift)。 |
| 无法导入或安装后找不到 | [LocalWebExtensionPackage.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/LocalWebExtensionPackage.swift) 导入本地副本；检查根级清单、目录内符号链接或特殊文件、CRX 封装以及 WebKit 返回的清单诊断。CRX2 / CRX3 拆取 ZIP 载荷，不验证发布者签名；只安装可信来源。 |
| 可安装但弹窗不工作、标签页信息不对、Cookie 串会话 | [WebExtensionScope.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebExtensionScope.swift) 负责 WebKit action / tab 适配；对照 [WebController.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 的网站存储切换。检查页面与扩展是否绑定同一个 `WKWebExtensionController`，其默认网站存储是否就是页面的实际 `WKWebsiteDataStore`；再检查清单权限、当前标签与具体 API 兼容性。不要放宽网站权限或合并数据仓库来让测试通过。 |
| 关掉重开后状态不对，或停用后仍在运行 | [WebExtensionHost.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebExtensionHost.swift) 将 `installed.json` 与扩展包副本保存到会话文件旁的 `Extensions/<Profile UUID>/`，以固定的安装 ID 恢复扩展上下文。检查是否启动了同一会话、同一 Profile、并等待启用项加载；区分目录损坏、包加载失败与停用状态。不要用空清单覆盖损坏数据或修改原始插件。 |
| 固定后地址栏没有图标，或重启后图钉丢失 | 同一份 `installed.json` 的 `pinned` 和 `toolbarOrder`。旧清单没有这两个字段时按未固定读取，不要因此把清单判为损坏，也不要整文件重写。停用的扩展保留图钉，启用后回到地址栏右侧、拼图按钮左边。图标、菜单和弹窗锚点在 [WebExtensionMenu.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/WebExtensionMenu.swift)。 |
| 窗口变窄时地址栏被挤没，或多出来的固定按钮只能靠看不见的横滑 | 按 [窗口变窄时收起](#窗口变窄时收起) 从左边收进菜单。收起不等于取消固定。不要把 `ScrollView` 再加回去。 |
| 拖动地址栏图标后顺序还原，或菜单一点图钉就关掉 | 松手才调用 `reorderPinned`。拼图按钮必须留在固定按钮右侧，避免钉住第一项时重建视图。见 [拖拽排序](#拖拽排序)。 |
| 菜单里没有快捷键，或菜单开着时 ⌘ 快捷键失效 | 行内灰色快捷键只负责显示。带 ⌘、⌥、⌃ 的按键必须交回浏览器和扩展运行时。见 [菜单里的快捷键](#菜单里的快捷键)。 |
| 拼图按钮右上角有红点 | 这是已去掉的未读提示，不要加回。见 [拼图按钮不加红点](#拼图按钮不加红点)。 |

## 固定到地址栏

拼图菜单是 `NSPopover`（`.applicationDefined`），不是 `NSMenu`。系统菜单会把动作图标画成模板图，诊断也读不到彩色像素。面板标识是 `ArcReplica.Extensions.Panel`，拼图按钮锚点是 `ArcReplica.Extensions.PopupAnchor`，行内图标标识是 `ArcReplica.Extensions.MenuIcon.<名称>`。超过 8 个扩展时面板顶部有搜索；一个都没固定时提示「点击右侧图钉，固定到地址栏」。

已启用的扩展按「先固定、再未固定」排列。行尾图钉只切换是否出现在工具栏，不运行扩展，菜单也不因此关掉。固定后的按钮排在地址栏右侧、拼图按钮左边；新固定的放在最靠近拼图的一侧（`toolbarOrder` 最大）。点击按钮运行动作，弹窗锚在这个按钮上。右键可以取消固定、左右移动、打开扩展自己的菜单项和命令、选项页、管理或移除。

`pinned` 和 `toolbarOrder` 随 `installed.json` 按 Profile 保存，写入在 [WebExtensionHost.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebExtensionHost.swift) 的 `setPinned`、`movePinned` 和 `reorderPinned`。解码时缺字段就是未固定，不能把旧清单当成损坏。停用只是先从地址栏拿掉按钮，图钉还在；移除才一起删掉。没有浏览器动作的扩展仍然可以固定，点下去如果动作不可用就没有任何效果，工具提示说明原因。新安装不要自动固定。

菜单和工具栏分开实现，但共用 [WebExtensionMenu.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/WebExtensionMenu.swift) 的上下文菜单。改一边时不要另做一套图钉状态。

### 拼图按钮不加红点

拼图按钮是 `ExtensionsMenuControl`，系统符号 `puzzlepiece.extension`，锚点 `ArcReplica.Extensions.PopupAnchor`。它只显示这个图标。用户已要求去掉按钮右上角的红色圆点：未固定扩展即使带有未读 `badgeText`，也不在拼图上汇总，也不把工具提示改成「有扩展徽章未读」。

扩展自己的徽章文字仍用 `ExtensionBadgeView` 绘制：菜单行在图钉左侧，已固定按钮在图标一角。颜色保持红色，因为 `WKWebExtension.Action` 没有背景色。去掉圆点时不要把这些文字徽章一起删掉。

不要恢复 `attention`、`hidesUnreadBadge`、`acknowledgeHiddenBadges` 或 `WebExtensionActionChrome.unread`，也不要为了熄灭圆点去改 `hasUnreadBadgeText`。`最近的修改记录.md` 里 2026-11-30「拼图按钮上会出现红点」是旧行为，以本节为准。

### 窗口变窄时收起

地址栏宽度由 [BrowserToolbar.swift](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) 量三次：整条工具栏、左侧（侧栏和导航）、右侧（分屏和更多）。左右两侧包在各自的 `HStack` 里，间距仍是 12，不要为了测量把按钮间距改掉。水平内边距在测量之外。

[WebExtensionPinBudget](../../../source/Sources/ArcReplicaKit/Features/Browser/WebExtensionMenu.swift) 给中间网址区域留 `addressGroupFloor`（280pt），再扣组间距 60、拼图按钮 28 和分隔线 8。每个固定按钮占 28pt。还没量到宽度时先全部显示，避免第一帧闪空。左侧或右侧暂时是 0 时，分别按 150 和 64 估计。

放得下的是 `toolbarOrder` 靠后的那些，也就是靠近拼图的一侧。靠左、先固定的按钮先收进菜单，**仍然算已固定**，实心图钉还在。拼图按钮的提示写「另有 N 个固定项收在菜单里」，菜单顶部写「窗口较窄，靠左的 N 个固定按钮收在菜单里」。不要再用没有滚动条的横向 `ScrollView`，也不要因为收起就把 `pinned` 写成 false。

### 拖拽排序

地址栏上按下后移动超过 4pt 才算拖，没超过就仍然是点击运行。拖动过程只改 `PinDragSession` 的预览顺序，经 `onChange` 写入视图的 `@State`；它不是 `ObservableObject`，不要做成 `@StateObject`。松手且顺序变了才调用 `reorderPinned`，没变或取消不写盘。`reorderPinned` 只重排当前已启用的固定项，顺序与现在相同时直接返回。加载、卸载和徽章引起的界面刷新走 `invalidateAppearance`，留到下一轮；用户固定或排序仍在 `save` 里立刻通知。原因见[一打开就退出](webkit-navigation.md#一打开就退出)。

拖放目标是窗口里其他可见的固定按钮，按中点决定插到谁前面。已经收进菜单的按钮不在工具栏上，拖不到它们前面；这些项仍用右键「向左移动 / 向右移动」。不要每拖过一个按钮就写一次 `installed.json`。

钉住第一个扩展时，工具栏会在拼图左边插入按钮。拼图按钮必须一直是这一组的最后一个子视图，否则 SwiftUI 会拆掉它，打开的菜单跟着消失。从菜单运行扩展时，先关掉菜单弹层，下一轮 run loop 再弹出动作弹层；同一轮在同一个锚点上换弹层会失败。选项页继续用扩展自己的 `webViewConfiguration` 放在按钮弹层里，不要改成普通标签。

### 菜单里的快捷键

名字右侧的灰色文字来自 [WebExtensionScope.shortcutLabel](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebExtensionScope.swift)。优先 `_execute_action`、`_execute_browser_action`、`_execute_page_action`；这些没有按键时，用第一条有 `activationKey` 或菜单 `keyEquivalent` 的命令。显示顺序是 ⌃ ⌥ ⇧ ⌘ 再加主键。这只是展示，不另注册一套快捷键。

真正执行仍走 `performShortcut`：只有带 ⌘、⌥ 或 ⌃ 的按键才交给当前页面的扩展运行时，焦点在文本框里时不抢；没有登记这条快捷键就不会吃掉按键。菜单自己的本地监视只处理没有这些修饰键的 Esc、方向键、回车和空格（空格切换当前行的图钉），并且只在菜单或本窗口是 key window 时处理。带修饰键的事件必须原样返回。`case 36, 76 where plain` 里的 `where` 只约束最后一个键码，Return（36）和数字键盘 Enter（76）都要各自写 `where plain`。

### 先不要做

- 不要按站点再做一套权限。安装时已经按清单授予。
- 不要把选项页开成普通标签。扩展页必须用它自己的 `WKWebView` 配置。
- 不要新安装就自动固定。
- 不要为了徽章颜色去猜 WebKit 没提供的字段。

## 批量导入时的启停

从原 Arc 的 `Extensions/` 批量导入时，启停读 [ArcExtensionState.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcExtensionState.swift)：`Secure Preferences` 里该扩展的 `disable_reasons` 非空，或显式 `state == 0`（Chromium 的禁用值），则 `installArchived(enabled: false)` 再走 `setEnabled(false)`。字段缺失或 `state == 1` 视为启用。文件读不到时返回空集，导入仍全部启用。本机样本里停用项只有非空 `disable_reasons`，记录里没有 `state` 字段；`state == 0` 由合成夹具覆盖，改判据前再看真实文件。本页的本地安装、启停和 `installed.json` 是另一条路径。

清单与启用状态按 Profile 保存；对已经按 Space 隔离 Cookie 的站点，扩展运行时及 `storage.local` 同样隔离。不要假定所有站点都按 Space 隔离，参见 [网站存储规则](webkit-navigation.md#指定站点按-space-隔离-cookie)。安装时只授予清单声明的所需权限；支持 Manifest V2 / V3 的适用部分，并不等于 Chrome API 全量兼容、可从 Chrome 网上应用店安装，或可共享 Chromium 的已安装扩展与登录数据。系统密码扩展的 XPI 诊断、原生助手及配对另见 [凭据与通行密钥](credentials-and-passkeys.md)，不能用普通 ZIP 能加载来证明网页回填有效。

## 在真实 WebKit 中验收

在项目根目录构建应用包，再分开运行验证命令，保留各自退出状态：

```sh
make debug
python3 tools/validate_web_extensions.py
```

[验证驱动](../../../tools/validate_web_extensions.py) 使用本机 Chrome 打包 CRX 测试夹具；Chrome 不在默认路径时用 `--chrome /path/to/chrome-executable`。诊断 [WebExtensionUIRunner.swift](../../../source/Sources/ArcReplicaKit/Diagnostics/WebExtensionUIRunner.swift) 启动应用窗口和原生扩展弹窗，用临时会话与回环 HTTP 服务执行安装、退出、重启两阶段：检查取消安装与拒绝损坏 CRX、ZIP / CRX 激活、脚本注入、真实 HTTP Cookie、Profile / Space 隔离、同一标签的 `tabs.update` 以及启停和移除。确认两个阶段的 `failed` 均为零；构建成功、包解析成功或通过占位脚本不代表这些运行行为通过。诊断覆盖宿主安装与弹窗路径。扩展列表现在是面板而不是 `NSMenu` 时，彩色动作图标仍要从标识 `ArcReplica.Extensions.MenuIcon.<名称>` 的图像读到，拼图按钮的锚点标识保持 `ArcReplica.Extensions.PopupAnchor`。

这套诊断不覆盖图钉、溢出、拖拽和菜单快捷键。改这些行为时另从实际工具栏验收，至少核对：点拼图打开面板且菜单不因钉住第一项而关掉；彩色图标仍能按上面的标识读到；钉住后的动作弹窗锚在该按钮而不是拼图上；窗口变窄时靠左的按钮收进菜单但 `pinned` 仍为真；拖动松手后重启，`toolbarOrder` 还在；带 ⌘ 的快捷键在菜单打开时不会被吃掉。文件选择器和权限对话框也沿用同一次真实操作，不要用占位菜单或假图标代替。

验证用户提供的 `chrome-switch-user` 时，可用 `python3 tools/validate_web_extensions.py --original /path/to/chrome-switch-user` 加载未修改样例。这个用例仅检查原版弹窗脚本初始化、存储与当前标签读取，不调用远程签发接口或切换真实账号；用本地夹具分别验证 Cookie 与标签操作。原样例路径由操作者提供，不将私人路径、插件内容、账号标识、站点或会话值写入仓库。

换成其他扩展时，先记录实际清单版本、包格式、入口（弹窗、后台或内容脚本）及所依赖的权限和 API，再对已声明支持的功能逐项添加本地用例。分别报告导入、上下文加载、入口执行、关键 API 行为和业务端到端结果；只报告已验证到的那一层。
