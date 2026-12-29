# Arc 1.168.0 逆向记录

本文件记录首轮安装包静态分析。0.2.0 随后的原用户工作区读取、继承及验证单列在 [配置复用说明](ARC-CONFIGURATION.md)，不应把这里的首轮数据访问范围当作后续导入流程的描述。

## 样本与结论

样本来自 `/Applications/Arc.app`，版本 **1.168.0**，构建 **88413**，标识 `company.thebrowser.Browser`。主程序为 x86_64/arm64 通用 Mach-O；本次指令和 Ghidra 分析针对 arm64。完整二进制哈希、arm64 UUID、资源哈希和签名输出保存在 `bundle.json`，每个地址均对应这个样本，不能直接套到其他版本。

观察到的结构是原生 Swift 产品层与 ArcCore 浏览内核分层。主程序链接 AppKit、SwiftUI、Combine、WebKit、CloudKit 等系统框架，以及 ArcCore、Sparkle、Lottie。ArcCore 自报 **155.0.8059.40**，具有 Renderer、GPU、Alerts 及 Aperitif 变体的 helper，是 Chromium 派生运行时的证据；主程序同时链接 WebKit，并不意味着主浏览引擎就是 WebKit。

本次主程序含 **269,000** 个 `LC_FUNCTION_STARTS` 条目，保留的已定义符号仅 **859** 个，大量 Arc 函数已被剥离名称。**Swift ABI 元数据比符号表更有用**：解析 `__swift5_types` 和 field descriptor，得到 **10,981** 个名义类型描述及字段；另有 **302** 条原始构建路径指向 `Frameworks/ARC/Sources/`。这恢复的是模型名称、模块边界和存储字段，不是原始 Swift 函数体。

## 可信度约定

- **直接观察**：安装包属性、段/地址、类型字段、资源内容和实际指令。
- **行为依据**：官方产品说明；与这个安装版本可能有细微差异。
- **推断**：从多个证据归纳的职责和数据流，不宣称已还原全部内部实现。
- **复刻验证**：独立程序运行结果，不等于原版 Arc 的动态测量。

没有读取原版用户会话，没有调用其账户或云端私有接口。`public-endpoint-paths.json` 仅列编译产物中的主机/路径线索，不含 query，不是经过验证的服务 API 合约。

## 原版模型及对应实现

| 原版类型与地址 | 直接恢复的字段 | 解释及复刻 |
| --- | --- | --- |
| `BaseModels.SpaceModel` `0x103c9a4b0` | `id, title, containerIDs, customInfo, profile` | Space 关联 Profile，拥有容器；复刻的 `Space` 保存 Profile ID、主题及标题 |
| `BaseModels.SpaceModel.ContainerType` `0x103c9a4cc` | `unpinned, pinned` | 区分临时和固定容器；复刻使用 `TabLocation` |
| `BaseModels.SidebarItem` | `id, title, childrenIds, parentID, data, createdAt, isUnread, originatingDevice` | 原版是通用树结构；复刻的一层文件夹是简化实现 |
| `BaseModels.SidebarContainer` | `items, spaces, topAppsContainerIDs` | Favorites 对应顶部应用容器，属于 Profile 范围的组织层 |
| `BaseModels.SidebarTab` | `savedURL, savedFavicon, savedTitle, savedMuteStatus, customInfo, referrerID, activeTabBeforeCreationID, timeLastActiveAt, liveItemID` | 持久快捷项与活网页生命周期分离；复刻用 `pinnedURL`、`customTitle`、`suspended` 区分 |
| `BaseModels.SidebarSplitViewData` | `itemWidthFactors, layoutOrientation, timeLastActiveAt, customInfo, focusItemID` | 原版保存比例、方向和焦点；复刻只保存二窗格关系与方向 |
| `StorableSidebar.StorableSidebar` `0x103cef71c` | `version, sidebar, sidebarSyncState, firebaseSyncState` | 有版本的本地状态与同步状态并存；复刻只实现本地状态及备份 |
| `Storable.StorableDataStore` | `readSyncThrowing, saveSyncThrowing, deleteSync, deleteAllSync, restoreFromBackup, allStoredFiles` | 显式失败和恢复接口；复刻的 `StateRepository` 遵循同类约束 |
| `Storable.StorableDataStoreImpl` | `fileURL, fileName, queue, jsonEncoder, jsonDecoder, dateFormatter, dateProvider` | JSON/串行 IO/时间依赖是可观察字段，具体原始备份算法未完整还原 |
| `Archive.AutoArchiveInactiveThreshold` `0x103cbcd90` | `twentySeconds, oneHour, sixHours, twelveHours, twentyFourHours, sevenDays, thirtyDays, never` | 包含调试选项和生产选项，不能把所有枚举值都当公开设置 |
| `Archive.AutoArchiveTimeThresholdsPerProfile` `0x103cbcdc8` | `thresholds` | 归档配置按 Profile 保存；复刻每 Profile 独立配置 |
| `BoostsClient.BoostData` `0x103cade94` | `data, type, hostPattern, author, title, signature, lastModified, isActive, forkedFromSnapshotID, forkedFromBoostID` | 原版还有签名、来源和分享概念；复刻只做本地 CSS |
| `BoostsClient.BoostDataComponent` `0x103cadfd4` | `css, js, font, textTransform, textZoom, colorScheme, zaps` | 原版 Boost 是多组件；复刻并未实现 JavaScript、可视化 zaps 或分享 |

未在表中给出地址的类型，可以在 `swift-types.json` 按完整名称搜索。元数据解析器只处理 module/class/struct/enum 上下文；扩展和匿名泛型上下文可能得到不完整限定名，如单独的 `CodingKeys`，应结合字段、地址和邻接类型判断。

## 指令级证据

`disassemble.py` 以 Mach-O 的实际装载地址扫描 ARM64 `ADRP + ADD` 引用，结合 `LC_FUNCTION_STARTS` 划定函数范围。共记录 **14** 条目标字符串、**30** 处引用，导出 **22** 个不同函数。扫描不覆盖所有字符串编码和引用方式，计数不是完整调用图。

| 入口 | 证据 | 可以支持的结论 |
| --- | --- | --- |
| `0x1005a15b4`、`0x1005a2938` | 引用 `autoArchiveTimeThresholdsPerProfile` | 存在该键的配置处理路径；不能仅凭字符串就断言哪个是完整 encoder/decoder |
| `0x100ceea7c`、`0x100cf071c` | 同时引用 `itemWidthFactors` 和 `timeLastActiveAt` | 与分屏数据序列化/键处理一致；精确签名仍未恢复 |
| `0x100d8868c`、`0x102e215b8` | 引用 `StorableSidebar.json` | 本地侧边栏存储初始化/访问路径的定位点 |
| `0x10158de44` | 枚举分支和各归档阈值的说明字符串 | 可恢复阈值名称到显示文案的映射，不能把这个显示函数当真正计时判定函数 |
| `0x1018c57b4`、`0x1018ca204` | `Auto archived %d tabs` | 自动归档执行/日志相关路径，需进一步数据流确认具体职责 |
| `0x101f619e4` | `setAutoArchiveTabsTimeThresholdForProfile(state:profile:archiveType:threshold:)` | 每 Profile 修改归档设置的可靠追踪入口 |

例如 `0x10158de44` 首先截取参数低 8 位，用比较与分支区分枚举值。逐支检查后可以写出以下**人工语义整理**：

```text
0 -> 调试用 20 秒
1 -> 1 小时
2 -> 6 小时
3 -> 12 小时
4 -> 24 小时
5 -> 7 天
6 -> 30 天
7 -> 永不
```

邻近 `0x10158e178` 的 `and / cmp #7 / cset / ret` 与 `never` 判断一致，但没有使用它来修改原程序。显示函数中的比较不能证明实际归档流程的全部保护条件。

**反汇编工具的名称陷阱**：LLVM 对已剥离函数会沿用前面最近的残存符号，输出中可能出现 `SwiftSoup...+很大偏移` 或 `_xmlXPathRegisterNs+地址`。这些是显示标签，不是正确函数归属。必须以地址、函数起止、真实引用和类型元数据为准。

Ghidra 处理使用普通 Mach-O loader，保留工程 `ghidra/ArcAnalysis.gpr`。仅对上述目标反汇编和反编译，没有对全部 269,000 个函数做完整自动分析；没有导入全部系统依赖库和 ArcCore。因此 C 伪代码会保留 `undefined` 类型及未解析调用，不应称为恢复的可编译 Swift 源码。具体成功数量以 `decompiled/manifest.json` 为准。

脚本额外把目标函数直接调用的已知 `LC_FUNCTION_STARTS` 入口登记为上下文函数，避免把邻近真实调用误当作 PIC 地址构造。这些只登记边界的上下文函数没有被完整反编译。仍有编译器优化、尾调用和类型推断歧义，原始 `.asm` 是判断某段指令是否真正位于目标范围的依据。

## 架构推断

```mermaid
flowchart TB
    UI[AppKit / SwiftUI 界面] --> App[SharedAppFeature / SharedWindowFeature]
    App --> Command[CommandBar / URLInputter]
    App --> Sidebar[BaseModels 侧边栏树]
    Sidebar --> Store[StorableSidebar / Storable JSON]
    Sidebar --> Sync[CloudKit / Firebase 同步模块]
    App --> Web[WebContent / 浏览内容生命周期]
    Web --> Core[ArcCore Chromium 派生内核]
    Core --> Helpers[Renderer / GPU / Alerts helpers]
    App --> Archive[Archive / Profile 归档设置]
    App --> Boosts[BoostsClient / BoostsEditor]
```

模块中存在 `ComposableArchitecture`、大量 `*.State`、`*.Action`、依赖闭包以及 `Shared*Feature` 类型，结合源路径可以推断原版广泛采用 reducer/状态驱动组织。没有据此假设所有模块都采用同一 TCA 版本，也没有恢复完整依赖图。

复刻采取对应的三个边界：Foundation 值类型状态模型、主线程可观察 Store、WebKit 运行时控制器。状态与网页进程分离，让固定标签在网页卸载后仍存在；根据 Profile 标识创建网站数据仓库，跨 Profile 移动标签时重建 controller；状态变更先校验后保存，避免界面动作留下悬空分屏或文件夹引用。

## 官方行为依据

- Space、固定标签、Favorites 和归档的产品分工，见 [Cure tab overload](https://start.arc.net/cure-tab-overload)。
- 关闭固定页、归档临时页、重置固定网址、分屏及 Command Bar 动作，见 [Command Bar Actions](https://start.arc.net/command-bar-actions)。
- Profile 对登录、Cookie 和历史的范围，以及分屏整体组织，见 [macOS 2022 release notes](https://resources.arc.net/hc/en-us/articles/20498417809815-Arc-for-macOS-2022-Release-Notes)。
- Peek、垂直分屏、延迟加载 Favorites，见 [macOS 2023 release notes](https://resources.arc.net/hc/en-us/articles/20498377604887-Arc-for-macOS-2023-Release-Notes)。
- 每 Profile 的归档设置与新版同步，见 [macOS 2024–2026 release notes](https://resources.arc.net/hc/en-us/articles/20498293324823-Arc-for-macOS-2024-2026-Release-Notes)。

安装包中保留的旧 Auto Archive 帮助链接本次已返回 404，因此未把该链接当作仍有效的证据。Aside 浏览代理认证失败的记录保存在 `official-research.json`；以上资料通过公开网页读取核实。

## 复刻验收及限制

核心模型的实际结果见 `core-checks.json`；覆盖 URL 解析、Favorites 可见性、固定页关闭、归档保护、恢复、跨 Profile 移动、最长域名匹配、未来 schema 拒绝覆盖、备份恢复，以及 3000 次确定性状态变更。

真实 `.app` 的结果见 `integration-checks.json`。它通过 loopback HTTP 服务验证 DOM、链接与历史、查找、Command-T 菜单派发、Boost CSS、恶意样式文本不被解释为 script、真实 Cookie 仓库隔离、两个 WKWebView 均挂载到原生窗口、侧栏收起后的内容保留，以及 JSON 会话往返。

这些检查没有验证 Chrome 扩展、商业网站登录、Arc 账户、Arc Sync、Arc Max、完整媒体权限、原版云服务互操作或全部菜单交互。原版自动归档完整条件和同步冲突算法仍未完整还原。复刻采用 WebKit，实际兼容性、DevTools 与 Chromium 不同。

Boost 按 `modern-web-guidance` 的 `security` 指南使用 “Prefer `textContent` or `innerText` over `innerHTML` when setting text content.” 样式作为 `callAsyncJavaScript` 参数传入，在 `.defaultClient` world 中创建 style 并写入 `textContent`；不拼接脚本或 HTML。也查阅了 `js` 指南，未为这个小型注入逻辑引入无关的新 API 或 polyfill。
