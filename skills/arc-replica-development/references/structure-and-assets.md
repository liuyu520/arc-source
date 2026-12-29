# 结构与资源开发

用于本项目模块重构、依赖整理、图标与品牌修改及开发入口维护。完整目录和扩展位置见 [DEVELOPMENT](../../../docs/DEVELOPMENT.md)，资源说明见 [ASSETS](../../../docs/ASSETS.md)，依赖来源见 [DEPENDENCIES](../../../docs/DEPENDENCIES.md)。下面保留会改变实现决策的约定，避免再复制一套手册或构建工具。

## 先确定修改归属

以 [Package.swift](../../../source/Package.swift) 的实际 target 依赖为准：

| 修改内容 | 复用位置及边界 |
| --- | --- |
| Codable 模型、状态约束、保存、输入解析、原 Arc 导入 | `ArcReplicaCore/Domain`、`Persistence`、`Navigation`、`Serialization`、`Import/Arc`、`Configuration`；Core 不依赖 AppKit、SwiftUI 或 WebKit |
| 应用身份、控件符号、图标别名、绘图与设计默认值 | `ArcReplicaDesign`；不依赖业务会话或原 Arc 配置 |
| 界面颜色、圆角、阴影、字号与动效的取值 | `ArcReplicaDesign/Theme/DesignTokens.swift`（[DesignTokens](../../../source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift)）。`Features/` 里不写内联的半透明黑白和数字圆角，见 [界面绘制](../../arc-ui-paint/SKILL.md) |
| 窗口、菜单、Store、网页控制和界面 | `ArcReplicaKit/Application`、`State`、`Commands`、`Engine`、`Features`、`UI/Components`；Kit 组合 Core 与 Design，经 `BrowserSession` 隔离具体内核 |
| 程序启动 | `ArcReplica/ArcReplicaMain.swift` 调用公开的 `ArcReplicaApplication.run()`；不重新塞入领域逻辑 |
| 路径、身份配置、哈希和应用验收启动 | [tools/arcdev](../../../tools/arcdev)；不要从有执行副作用的 probe 导入常量 |

上述源码路径相对 `source/Sources/`。跨文件或 target 移动时只公开实际需要的 API；当前库产品可被 SwiftPM 引用，但内部 Store 和视图未承诺外部兼容接口。`BrowserStore` 通过 `onCommandsChanged` 回调通知宿主重建菜单，避免恢复为对具体 `NSApp.delegate` 类型的依赖。

后台配置读取沿用 `ArcConfigurationReader`，后台保存沿用 `SessionPersistence`，按生命周期和性能重构时读[运行时与性能](runtime-and-performance.md)。`ArcNativeBridge` 是本地最小 Objective-C ABI target，依赖系统 Cocoa；它不包含原 ArcCore，也不意味着普通应用已使用原引擎。

结构重构保留现有 Codable 字段、原 ID 映射盐、Profile 标识和私有保存位置。更名或拆目录不应创建第二份配置或改变用户的独立模式。快照复用 `StateRepository.saveSnapshot(_:reason:)`，而非自行拼时间戳、复制 JSON；现有入口验证状态、限制原因字段并沿用原子写和私有权限。

## 依赖与工具入口

当前 Swift 包没有第三方依赖，运行时使用本地 targets 与 Apple 系统框架；Ghidra/JDK 和本机 ArcCore probe 是可选分析链，不加入应用依赖。先确认现有模块是否已覆盖需求，再决定是否新增库。确需新增包时，更新 Package.swift、生成的 Package.resolved 和依赖文档；没有外部包时不制造空锁文件。保持当前语言模式，语言迁移单独核对兼容性。

Python 工具复用 [project.py](../../../tools/arcdev/project.py) 的路径、`app_identity()`、`app_path()`、`executable_path()` 和流式 `digest()`，以及 [validation.py](../../../tools/arcdev/validation.py) 的 `run_app_check()`。后者统一临时会话、超时、日志和运行前后可执行文件指纹，支持对复制后的 app 指定 executable。读取报告的 `failed` 字段并核对 SHA，不能只看进程结束。

根目录 [Makefile](../../../Makefile) 已封装开发入口。扩展它或被调用的现有脚本，避免新建另一套 build/validate/package 调度；格式使用 `source/.swift-format` 与 `make format`。移动 Python 模块时重新检查基于 `__file__` 的根目录推导，不能照搬不同层级脚本的 `parents` 下标。

## 图标与应用身份

- 控件符号集中在 [BrowserSymbol.swift](../../../source/Sources/ArcReplicaDesign/Icons/BrowserSymbol.swift)，通过 `Image(symbol:)` 使用。动态导入名称通过 `NativeSymbolCatalog` 与 `Image(resolvingSymbol:fallback:)` 映射，不因 enum 不认识原值而丢弃数据。
- 原 Arc 名称别名只编辑 [NativeSymbolAliases.json](../../../source/Sources/ArcReplicaDesign/Resources/Icons/NativeSymbolAliases.json)。`NativeArcIcon` 继续处理整数/Unicode emoji 等原配置，避免再写一套解析逻辑。导入主题和宽度优先于设计默认值。
- 标签网站图标使用 `TabGlyph` 与 `FaviconRepository`，保留原图标优先级与 Profile 隔离；不要为资源整理新建另一条网络图标获取链。
- 应用图标的设计输入是 [AppIcon.json](../../../source/Sources/ArcReplicaDesign/Resources/Icons/AppIcon.json)。底色和字母颜色按 [应用图标颜色](../../arc-app-icon/SKILL.md) 改这一份。复用 `AppIconArtwork` 与 `ArcAssetTool`；`make assets` 导出 iconset、PNG、PDF、SVG，构建脚本再用 iconutil 生成 ICNS。修改源数据后重建，不分别编辑多个尺寸或已签名 app 内的生成文件。
- 名称、版本等使用 [AppIdentity.json](../../../source/Sources/ArcReplicaDesign/Resources/AppIdentity.json)，界面与 Info.plist 共用。最低系统声明与 Package.swift 保持一致；品牌变更不应改变会话身份。系统符号在当前机器可用，不等于最低系统已经验收。

## 侧栏底部布局

- 在 `SidebarFooter.swift` 调整底栏。左端「归档与历史」调用 `.library`，右端加号调用 `.newSpace`。两端保留等宽点击区域，中间的 Space 按钮组在可用宽度内居中。空间过多时仅中间区域横向滚动。图标何时因悬浮切换、何时把当前空间滚进可见区域，见 [Space 图标悬浮切换](../../arc-space-hover/SKILL.md)。[底栏实现](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarFooter.swift)
- 按每个 Space 的配置选图。原始 `arcIcon["icon"]` 为 `planet` 时使用带环行星。仅当 `arcIcon == nil` 且 `icon == "square.stack"` 时显示 8 pt 圆点。其他符号、表情和本地图片沿用 `NativeArcIcon`。用深浅标明当前空间，保留「切换到」辅助功能标签、选中状态和按 Space ID 操作的右键菜单。[资料库图形](../../../source/Sources/ArcReplicaDesign/Resources/Icons/SidebarLibrary.svg) · [行星图形](../../../source/Sources/ArcReplicaDesign/Resources/Icons/SidebarPlanet.svg)
- 比对截图时，可用临时会话在 320 pt 侧栏放一个行星和两个默认圆点，选中末项，核对整组居中、圆点深浅和两端对齐。再用 220 pt 侧栏放 15 个 Space，检查选中末项时两端按钮仍完整可见。若系统窗口截屏失败，可在测试进程内用 `NSView.cacheDisplay(in:to:)` 导出实际底栏。交互回归从项目根目录运行 `make build` 和 `make workspace-ui-checks`，其中浏览和重开两个阶段覆盖切换 Space 与会话恢复。[工作区检查](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

## 顶部收藏格

收藏格是侧栏顶部的一排圆角图标卡片，卡片本身不画网页。网站自动化只在页面里填写和点击，不修改这些卡片的按钮样式；编辑器的输入框样式留在输入框上。

收藏格位置如果出现一整块带滚动条的网页，那不是卡片被拉高，也不是自动化写坏了卡片样式。内容视图原点在左上角，打了 Tag 的预加载页以非空尺寸挂在这里，会正好压住收藏格，列表从这块下面才露出来。排到兄弟视图后面、或只把透明度设成 0，都盖不住网页自己的层。加载开始后要把这块移出窗口可见区域。处理见[启动后加载打了 Tag 的网站](runtime-and-performance.md#启动后加载打了-tag-的网站)。

## 侧栏与分屏拖拽宽度

- 左侧导航右缘和多分屏组的分隔条共用 [PaneDivider](../../../source/Sources/ArcReplicaKit/UI/Components/PaneDivider.swift)。按下时记下窗口坐标里的起点，拖动中只改界面，松手才写入 `BrowserState.sidebarWidth` 或 `widthFactors`，避免每移动一点就保存会话。分隔条跟着指针移动时，不能把 SwiftUI 手势的位移再叠加一次。双击侧栏分隔条恢复 `ReplicaTheme.sidebarDefault`；双击分屏分隔条把相邻两块均分。
- 侧栏下限 220，保证底栏两端按钮还在。上限 480，给长标题留位置。窗口放不下时，显示宽度临时让出 `contentMinimumWidth`，不改已经保存的偏好；窗口重新变宽后仍读保存值。两标签分屏继续用系统 `HSplitView` / `VSplitView`，它自己就能拖。
- 标识是 `sidebar.resize`。验收在运行时界面检查里向这条分隔条投递拖拽和双击，核对保存的宽度和分隔条位置一起变化，并且不能拖过下限。[RuntimeUIRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

## 侧栏自定义图标

- 固定标签、Favorites、文件夹和 Space 共用「更改图标…」。从右键菜单捕获目标 ID，传给 `SidebarIconRequest`。面板回调经 `store.change` 调用 `BrowserState.setIcon(_:for:)`。验收时选中一个标签，右键另一个收藏项改图标，确认改动只落到被右键点击的收藏项。[SidebarIconPicker.swift](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarIconPicker.swift) · [WorkspaceView.swift](../../../source/Sources/ArcReplicaKit/Features/Workspace/WorkspaceView.swift)
- 纯色图标写在同一个 `arcIcon` 字段：`{"color": "#FF3B30"}` 是圆角方块，加 `"shape": "circle"` 是圆形，由 `SolidIcon` 解析。面板的「纯色」行给 16 个色块、方形/圆形切换和系统颜色井；输入框也认色值，`#f68`、`F68`、`#FF6688` 都存成 `#FF6688`；先查 SF Symbol，所以名字全是十六进制的符号（本机只有 `abc`）仍按符号处理，要这个颜色就写 `#abc`。所有显示位置共用 `NativeArcIcon` 的同一分支，按各自尺寸填满并保留方块圆角，所以侧栏行、收藏格、文件夹、Space、标签样式前缀和命令栏不用逐个改。跟随会话保存、备份与同步，不需要迁移。[MigratedFeatures.swift](../../../source/Sources/ArcReplicaCore/Domain/MigratedFeatures.swift)
- 本地图片走「选择图片… → 预览 → 应用」。选文件后异步生成预览，结果返回时核对当前请求。只有点「应用」才写入图片，取消、选到损坏图片或切换输入时保留已保存的图标。「恢复默认图标」沿用同一写入入口传 `nil`。
- 复用 `IconImage.importing(_:)` 在文件授权有效期间读取图像。ImageIO 按方向生成等比缩略图，当前最长边为 128 像素，保留透明度，以 sRGB PNG 的 Base64 写入现有 `arcIcon.customPNG` 字段。会话和备份因此可以独立显示图片。侧栏、预览和命令栏共用 `NativeArcIcon` 按原色显示。标签清除显式图标后，`TabGlyph` 恢复按 Profile 获取网站图标的逻辑。[IconImage.swift](../../../source/Sources/ArcReplicaKit/UI/Components/IconImage.swift) · [NativeArcIcon.swift](../../../source/Sources/ArcReplicaKit/UI/Components/NativeArcIcon.swift) · [TabGlyph.swift](../../../source/Sources/ArcReplicaKit/UI/Components/TabGlyph.swift)
- 改动后用 `make build`、`make runtime-checks` 验收。现有夹具打开并取消系统选图面板，另以带透明区域的非正方形图片验证导入、删除源文件、会话重载和实际渲染。若改动文件选择回调或「应用」按钮，再用临时会话从面板选图、预览、应用并重开面板核对目标。纯色图标在窗口套件里走真实面板：点「红色方块」、输入 `#1A2B3C`、切到圆形后选「薄荷圆形」，再给文件夹和 Space 写入后保存重载，按像素取色核对中心颜色和透明圆角。[RuntimeUIRunner.swift](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

## SwiftPM 资源与复制后运行

本次工具链生成的 `Bundle.module` 访问器会先找 app 旁的 bundle，再回退到构建目录；在开发机器启动成功不能证明资源已打包。[DesignResources.swift](../../../source/Sources/ArcReplicaDesign/Support/DesignResources.swift) 先读取 app 的 `Contents/Resources/ArcReplica_ArcReplicaDesign.bundle`，再为 SwiftPM 命令行场景回退。

沿用 [build_app.py](../../../source/scripts/build_app.py)：在临时目录组装、复制资源、生成图标并验证签名，成功后替换当前 app。改变 target/资源 bundle 名称时一起更新复制路径、访问器和验收。不要仅凭本机构建目录仍存在就移除资源落点检查。

改动资源查找或打包后执行 `make relocation-check`。它复用原 HTTP 夹具与启动器，将 app 复制到临时目录并核对实际资源位于该 app 内，同时验证网页交互。细分检查的选择见[分析与验收](analysis-and-delivery.md)，无需为文档改动重新启动应用。

## 复用检查运行器

Core 与 Design 检查共用 [CheckRecorder.swift](../../../source/Tests/Support/CheckRecorder.swift)，对应 `ArcCoreChecks`、`ArcDesignChecks`，JSON 结构为 `checks/passed/failed`。本机重构时工具链缺少 XCTest，已经通过这套现有机制完成资源验收；增加同类检查时优先复用，不为运行它们强制安装 Xcode 或第三方框架。

`make check` 验证模型与资源，`make ui-checks` 验证最终 app，`make profile-checks` 使用合成目录；资源改动还要按需验证 app 打包和复制后运行。结构验收记录在 [structure-validation.json](../../../analysis/structure-validation.json)，它是当时版本与 SHA 的证据，检查数量不能固定为以后每次的合格门槛。只修改本技能时核对格式、路径与命令即可。
