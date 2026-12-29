# 原版 Arc 功能迁移与验收

样本为本机 `/Applications/Arc.app` **1.168.0 / 88413**。下文记录原版功能的证据、对应实现和待验收项。已发布的能力见 [README](../README.md#已实现)。

这些功能沿用现有命令、设置和 `arc://` 页面。模型回归见 `FeatureGapChecks`。私密子窗口、下载、首航拦截、标签音量、截图像素和站点搜索都有本地 WebKit 或窗口夹具，具体入口见[迁移回归审查](../skills/arc-feature-gaps/references/regression-review.md)。

- 每 Profile 内容规则、清除当前 Profile 的历史 / Cookie / 缓存、私密窗口（非持久 `WKWebsiteDataStore`，不写历史）。
- 命令栏追加本 Profile 的历史候选，不替换已有标签。
- 页面截图（复制、保存、标注）、快捷键写回 `userOverrides`、站点搜索（Tab）和空间背景色写入 `arcTheme`。
- 本地降级，而不是原版云能力：悬停卡片、标题整理、按历史补文件夹、播放条（不是系统画中画）、截图暂存、文本笔记、Boost 脚本、下载目录文件页、地图路线、选区翻译（公开 `TranslationSession` 构造从 macOS 26 起）、书签文件导入、默认浏览器确认。

仍不排期：Reader Mode、日历 / Outlook 预览、CloudKit 侧栏同步。系统画中画在 macOS 的 `WKWebViewConfiguration` 上没有对应开关。逐标签音量、本地画布、页内问答和局部截图已接到现有命令；音量写 `BrowserTab.mediaVolume` 并作用到页面里的音视频元素，画布不读取 Easel 云端正文，问答只摘页面里对得上的句子。

证据来源固定为三处，不再引入其他样本数据：

- [swift-types.json](../analysis/swift-types.json)：10,981 个 Swift 名义类型描述；下文括注的模块名和类型数都取自这里。
- [source-paths.json](../analysis/source-paths.json)：302 条内嵌源文件路径，用于确认模块确实存在，例如 `BoostsEditor/JS.swift`、`MediaControlsFeature/MiniPlayerFeature.swift`、`WindowState+InstantLinks.swift`。
- 原版可执行文件的字符串：`strings -a /Applications/Arc.app/Contents/MacOS/Arc`，用于取得用户可见文案，例如 `Tidy unpinned tabs in this space`、`Hint for using the Tab key to enter Site Search`、`Adjust Tab Volume`。

Swift 类型数和字符串条数随样本版本变化，下文数字对应本样本，不作为永久常量。

## 侧栏工作台

原版把侧栏当成工作台，复刻版目前只把它当标签列表。这几项都挂在同一段侧栏视图上，属于增量扩展。

| 能力 | 原版证据 | 复刻版现状 | 复用入口 |
| --- | --- | --- | --- |
| 标签音频指示与静音 | `Adjust Tab Volume`、`browserIsPlayingAudio`、侧栏扬声器图标 | **已迁移播放指示、静音和逐标签音量**。音量写入 `BrowserTab.mediaVolume`，作用到页面音视频元素；`_setMediaVolumeForTesting:` 仍是测试接口，没有拿来当正式音量。 | [WebController](../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift)、[SidebarView](../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) |
| 悬停预览 | `SidebarPreviewHoverTracker`、`BaseModels.HoverMetadata{itemID,frameInWindow}`、`ItemPreviewPresenter` | 侧栏悬停后显示标题和域名，不显示完整网址；已加载的标签会附一张截图。不是原版的独立预览窗 | 同上 |
| Tidy Tab Titles | `SidebarTidyButton`、`BundledTidyTitles`、`TidyTabTitles.TidyTabTitle` | Today 区有「整理」。只去掉和主机名对应的标题后缀，不调用云端改名 | `TidyTabTitles` |
| Live Folders | `AutomaticLiveFolderDataSource`、`LiveFoldersFeature`(19 类型) | 设置里按域名从本 Profile 历史补进文件夹，不删除已有标签，不连接 Slack 或 Notion | `LiveFolderRule` |
| 媒体迷你播放器 | `MediaControlsFeature/MiniPlayerFeature.swift`、`Close Mini Player`、`PictureInPicture`(42 类型) | 播放条可定位、静音和调音量。macOS 没有画中画配置项，所以不是系统画中画 | 播放条 |

## 页面级工具链

原版是 Capture → 标注 → 暂存 → 文档。复刻版已有本地降级，云端正文仍然没有。

- **截图与局部截图**：命令可复制、保存、标注，或先截整页再按拖出的区域裁切。
- **App Tray 暂存栏**：标注后的图片可放进暂存，并在资料库「文件」页打开。不是屏幕边缘拖放。
- **Easel 与 Notes**：资料库有文本笔记和本地画布（`arc://canvas/`）。原版云端正文不在本机，不能声称已迁移。保留项可以另开一张空画布。
- **Boost 的 JS 侧**：设置里可以按域名另存一段页面脚本，和 CSS 一起在启用时运行。
- **资料库文件页**：有笔记、画布、文件和截图。文件页只列当前 Profile 的下载目录，不读取文稿或桌面。

## 命令栏与搜索

原版命令栏的核心差异是“输入即结果”，复刻版仍以命令和标签为主。

- **站点搜索**：设置里可选默认引擎和关键词。命令栏输入关键词后按 Tab。没有单独模板时仍回退 Google。
- **Instant Links**：历史候选、地图路线、航班搜索和图片搜索。航班只打开公开搜索页，不订票。
- **Arc Max 系列**：页面摘要和页内问答都只摘当前页原文。标题整理不是云端改名。
- **复制为 Markdown**：**已迁移**（0.6.2 起）。原版 `Copy link as Markdown` 对应 `.copyMarkdownLink`，格式化逻辑在 [MarkdownLink](../source/Sources/ArcReplicaCore/Domain/MarkdownLink.swift)，侧栏右键与命令面板均可用；标题的方括号/反斜杠与网址的括号/空格会转义。
- **搜索历史进命令栏**：已追加本 Profile 的历史候选，不替换已有标签。

## 浏览器底座的初始盘点

| 能力 | 原版证据 | 可用系统接口 |
| --- | --- | --- |
| 广告与追踪拦截 | `AdBlocking`(34 类型，含 `ManageAdBlockersDialogContext`)、"Block Ads & Trackers"、"Choose an ad blocker to use for your %@ profile" | `WKContentRuleListStore.default()` 与本机 SDK 头文件核对通过 |
| 私密窗口 | `incognito` 84 处、`isIncognito`、`incognitoBrowserContext` | `WKWebsiteDataStore.nonPersistent()` |
| 清除浏览数据 | `Clear Browsing Data` | `removeData(ofTypes:modifiedSince:)`，仓库内 [CookieLifetimeCheck](../source/Sources/ArcReplicaKit/Diagnostics/CookieLifetimeCheck.swift) 已有同类调用 |
| 从其他浏览器导入 | `ImportFeature`(70 类型)、`ImportKeychainView`、`FullDiskAccessAuthorizer`、"Import from Safari" | 可仿 [ArcConfigurationReader](../source/Sources/ArcReplicaCore/Import/Arc/ArcConfigurationReader.swift) 的只读来源定位 |
| 快捷键自定义界面 | `KeyBindings`(14 类型，含 `KeyBindingMenuManager`、`StorableKeyBindings`)、"Keyboard Shortcut" | 写入侧缺失；读取侧 `BrowserCommandDefinition.effectiveShortcut` 已实现 |
| 空间主题编辑 | `WindowThemeUI`(11 类型)、`SpaceStyleEditor`(19 类型) | `Space.arcTheme` 已保留，界面上只读背景色 |
| 页面翻译 | `Translation`(15 类型，含 `TranslateBubble`、`UndoAction`)、"Translate this page to %@?" | `Translation.framework` 存在；`TranslationSession` 需 macOS 15，部署目标为 14 时须 `@available` 门控 |
| 设为默认浏览器引导 | `StorableDefaultBrowserPrompts.json`、"Make Arc your default browser" | Info.plist 已注册 http/https；引导界面缺失 |

## 低置信度，暂不投入

原版字样存在但证据链不完整，先记录不排期：Reader Mode（仅 "Add to Reading List" 一条）、日历/Outlook 预览（`[Previews]` 日志依赖第三方 OAuth）、`SidebarSyncCloudKit`(24 类型)（复刻版已有文件夹云同步可用作替代）。

## 三条可推广的模式

1. **侧栏即工作台**：音频状态、悬停预览、Live Folders、Tidy 都挂在侧栏同一位置。复刻版侧栏骨架（[SidebarView](../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift)、[BrowserSidebarIndex](../source/Sources/ArcReplicaCore/Domain/BrowserSidebarIndex.swift)）已支持逐项追加，不需要重构。
2. **入口收敛三处**：新功能一律注册进 `BrowserCommandID`（菜单、命令栏、快捷键自动三合一）、[ArcInternalPage](../source/Sources/ArcReplicaKit/UI/Components/ArcInternalPage.swift)（`arc://` 本地页）与 `SettingsView` 的 Section。原版对应物是 `ARCUI.CallbackMenuItem`(ARCUI 466 类型)。
3. **云能力本地降级**：Easel/Notes 用本地文档加导出文件代替 Firebase；AI 功能走系统能力或本地摘要，不引入账号体系。

## 迁移验证与待办

| 优先级 | 内容 | 验收方向 |
| --- | --- | --- |
| ~~P0~~ | 标签音频/静音 | 真实媒体夹具检查页面原有静音与音量、播放指示、动态插入元素和撤销覆盖后的恢复。 |
| ~~P0~~ | 内容拦截器 | 本地服务观察真实开关下的首航图片请求，以及编译期间关闭开关后的放行。 |
| ~~P0~~ | 清除浏览数据、私密窗口 | 私密子页复用来源窗口的临时 Cookie，下载文件可保存，普通标签、历史和下载记录保持隔离。Profile 清理使用跨重启的 Space 和第二个 Profile 作对照。 |
| ~~P0~~ | 复制为 Markdown | 已完成：`MarkdownLinkChecks` 11 项模型用例 + `tools/validate_runtime.py` 的真实侧栏菜单剪贴板断言 |
| ~~P0~~ | 命令栏纳入历史候选 | 与资料库共用历史索引。模型用例覆盖 Profile、已有标签和重复 URL，`ArcPerformanceTool` 比较连续输入多个前缀的耗时。 |
| ~~P1~~ | 快速截图、裁切与标注 | 从竖图和宽图的网页截图导出选区、核对色块和笔迹位置，并检查落在留白中的选区。 |
| ~~P1~~ | 快捷键编辑器（写回 `userOverrides`） | 在设置里把侧栏快捷键从 ⌘S 改为 ⌘U。当场检查主菜单，再分别派发新旧按键，确认只有新键能切换侧栏。 |
| ~~P1~~ | 站点搜索（管理与 Tab 直达） | 窗口用例走完输入关键词、Tab、输入搜索词、回车和目标 URL，另查 Little 窗口中的 Tab。 |
| ~~P1~~ | 空间主题编辑 | 在同一窗口选预设、输入自定义色，设置面板打开时即核对工作区像素。切换 Space 并返回后再核对两处配色，并从磁盘读回自定义颜色。 |
| P2 | 悬停卡片、标题整理、历史文件夹、播放条、标注暂存、文本笔记、本地画布、Boost 脚本、下载目录、地图路线、书签文件、默认浏览器、选区翻译、页内问答、局部截图、逐标签音量 | 重新继承用例检查笔记正文、画布笔画及暂存 PNG。实时文件夹删除和画布容量使用模型用例。其他能力按各自入口验收。 |

Easel 正文依赖云文档，Arc Max 依赖订阅。本机样本的 `StorableARCDocuments` 为空。表中的验收结果来自复刻版自己的合成夹具。
