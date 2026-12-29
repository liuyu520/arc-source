# 二次开发

在项目根目录执行 `make debug` 构建，`make run` 启动，`make check` 运行模型和资源检查。入口仍是 `source/Package.swift`，可直接用 Xcode 打开这个文件，或用 SwiftPM 命令开发。应用构建不需要 Ghidra、JDK 或原 ArcCore。

## 模块关系

```mermaid
flowchart TD
    App[ArcReplica 可执行入口] --> Kit[ArcReplicaKit 应用与功能]
    Kit --> Core[ArcReplicaCore 领域模型与配置]
    Kit --> Design[ArcReplicaDesign 图标与主题]
    Kit --> Bridge[ArcNativeBridge 可选本机内核接口]
    Config[ArcConfigTool 配置核对] --> Core
    CoreChecks[ArcCoreChecks 模型检查] --> Core
    AssetTool[ArcAssetTool 资源导出] --> Design
    DesignTests[ArcDesignChecks 资源检查] --> Design
```

三个库均提供 SwiftPM library product，可被本地其他包通过 `package(path:)` 引用。应用库的公开入口是 `ArcReplicaApplication.run()`，内部 Store、窗口及功能视图保持模块内可见，避免把当前 UI 实现变成外部兼容承诺。

| 目录 | 职责与扩展位置 |
| --- | --- |
| `source/Sources/ArcReplica` | 极小的 `@main` 入口 |
| `ArcReplicaCore/Domain` | Codable 模型、标签操作与状态约束 |
| `ArcReplicaCore/Persistence` | 原子会话保存、有效备份、私有快照 |
| `ArcReplicaCore/Navigation` | 输入解析；不依赖 WebKit |
| `ArcReplicaCore/Serialization` | 通用 `JSONValue`，保留未知字段 |
| `ArcReplicaCore/Import/Arc` | 原 Arc 格式、ID、导入验证及后台来源读取 |
| `ArcReplicaCore/Configuration` | 独立模式策略与显式跟随合并 |
| `ArcReplicaDesign` | 应用身份、类型化系统图标、导入图标别名、主题及图标生成 |
| `ArcReplicaKit/Application` | 启动、窗口、菜单和快捷键 |
| `ArcReplicaKit/State` | `BrowserStore` 协调领域状态、网页实例和保存；菜单变更通过回调通知宿主 |
| `ArcReplicaKit/Engine/WebKit` | 实际 WebKit 导航、Profile 数据仓库、下载与网页回调 |
| `ArcReplicaKit/Engine/BrowserSession.swift` | UI 使用的页面会话接口；具体渲染器负责视图、状态及导航 |
| `ArcReplicaKit/Engine/Native` | 仅临时本地验证入口使用的 ArcCore 适配 |
| `ArcNativeBridge` | 最小 Objective-C ABI 桥及与 probe 共用的私有接口声明，不包含原框架 |
| `ArcReplicaKit/Commands` | 类型化命令、快捷键覆盖、菜单/命令栏/工具栏/上下文共用处理 |
| `ArcReplicaKit/Features` | 按 Workspace、Sidebar、Browser、CommandBar、Peek、LittleArc、Library、Settings、Split 划分的界面 |
| `ArcReplicaKit/UI/Components` | 多个功能共用的原配置图标组件 |
| `ArcReplicaKit/Diagnostics` | 原有真实应用验收入口，依然测试正式 Store 和视图 |
| `tools/arcdev` | Python 开发脚本共用的路径、应用元信息、流式哈希和临时会话运行器 |
| `tools/native` | 独立 ArcCore 验证宿主，与正式 WebKit 应用分开构建 |

表中省略的模块路径都相对 `source/Sources/`。库之间由 Package.swift 的依赖约束隔离；Core 不引用 AppKit/SwiftUI/WebKit，Design 不依赖业务会话或原 Arc 配置。

## 常见修改

新增标签操作时先扩展 `BrowserState`，在 `ArcCoreChecks` 中核对引用、排序和 Profile，再由 `BrowserStore.change` 调用。UI 不直接写会话 JSON。需要快照时用 `StateRepository.saveSnapshot(_:reason:)`，它复用会话验证、原子写和 `0600` 权限，并使用独立名称避免同秒覆盖。

兼容新的 Arc 字段时修改现有 Import/Arc 导入器和验证器，保留原 `arcID` 与未知字段。默认仍为完整继承后独立保存；模式由 `ArcConfigurationPolicy` 决定。用户没有启用自动跟随时，不因重构或重新导入而打开它。

运行期间读取配置用 `ArcConfigurationReader`；`ArcConfigurationImporter.readVerifiedState` 仍可调用，它委托给同一个后台服务。显式跟随每次只读取一个不可变来源快照，完成后与当前 Store 合并，不使用请求发起时的旧本地状态覆盖用户修改。新增异步配置事务时沿用 Store 的请求代次失效检查，覆盖退出和 dispose；不要在 Timer 回调中直接读取/校验完整来源。首次启动的会话读取与迁移目前仍同步执行。

新增界面优先放到对应 Features 目录，共用小视图放 UI/Components；系统图标与原图标别名按 [资源说明](ASSETS.md) 维护。修改菜单到 Application，修改页面加载、下载或导航策略到 Engine/WebKit。Core 保持可单独使用的领域库；`BrowserSession` 统一页面接口，具体实现为 WebController 与实验 NativeSession；新增内核沿用已验证契约，不让界面直接访问 WKWebView。

配置 App 的名称、版本等使用 `ArcReplicaDesign/Resources/AppIdentity.json`。构建脚本与运行界面读取同一份数据，存储目录和 `ArcIdentity` 的映射盐保持稳定。`Package.swift` 的产品/目标名属于代码接口；更改产品名时同时调整导入方。最低部署版本在 Package.swift 与 AppIdentity 中需保持一致。

## 检查与构建

| 命令 | 用途 |
| --- | --- |
| `make debug` / `make build` | 构建开发/发布程序。默认使用 ad-hoc 签名。`ARC_REPLICA_SIGNING_IDENTITY` 可指定 Apple 团队证书指纹，`ARC_REPLICA_PROVISIONING_PROFILE` 可指定已获批的浏览器通行密钥描述文件。同时指定时证书必须属于该描述文件 |
| `make check` | 签名描述文件匹配、核心 UI 报告的失败与跳过逻辑、模型（含状态机和 Arc 配置夹具）和设计资源检查 |
| `make ui-checks` | 实际 app 的网页、Profile、分屏、配置继承及独立模式检查 |
| `make core-ui-checks` | 构建发布版后串行执行各组。查看 `analysis/core-ui-checks.json` 的本轮编号、构建指纹、各阶段状态和首个失败原因；独立组在其他组失败后继续运行。单独运行 `python3 tools/validate.py --workspace` 可在两次独立启动中重测命令栏、页面查找、Space、分屏、归档及历史。两次启动共用临时会话和本地 HTTP 夹具，结果写入 `analysis/workspace-browse-checks.json` 和 `analysis/workspace-reopen-checks.json`。`--scenario command-bar` 只跑该场景及其前置步骤，不重开进程。失败的检查可带 `expected`、`observed` 和 `error`；有界面现场时，同目录还会留下对应的 `*.probe.json`。页面骨架在 `source/Fixtures/webkit/`。 |
| `make relocation-check` | 将 app 复制到临时目录，验证资源落点和完整网页交互 |
| `make profile-checks` | 合成目录中的 Chromium 副本检查，不重新复制个人数据 |
| `make runtime-checks` | 检查窗口释放、分屏缓存、命令、Profile 和登录状态。单独运行 `python3 tools/validate_cookie_lifetime.py` 可复测最后一个窗口关闭时的 Cookie 超时弹窗。本地 HTTP 服务按所选按钮控制响应，外部进程检查应用退出，重启后检查标签页和登录身份。 |
| `make download-checks` | 检查带 Cookie 的流式下载、退出和跨进程续传。第二个进程从下载列表点「继续」，服务端核对身份和 Range，驱动程序逐字节检查落盘文件。 |
| `make native-ui-checks` | 临时宿主中验证原生工作区、双 Profile Cookie 与 SDK 退出 |
| `make ui-latency-checks` | 用 100 个标签和 1,000 条历史测量 ⌘T 到编辑器取得焦点、输入到指定历史候选出现、切换 Space 到目标网页收到方向键。10 个新进程各测首次和随后三轮操作，并记录进程启动至命令栏可输入的时间。原始样本、中位数和 P95 写入 `analysis/workspace-latency.json`。 |
| `make performance-checks` | 合成模型基准，不加载个人网页；完整冷查询和缓存查询分别记录 |
| `make assets` | 从同一绘图数据导出图标集和矢量预览 |
| `make format` | 用项目 `.swift-format` 格式化 Swift 源码和检查 |
| `make package` | 校验已验证的最终程序并打包，日志写入排除项 |

构建产物仍是 `source/.build/Arc Replica.app`，资源预览在 `source/.build/DesignAssets/`。构建先在临时目录组装并核验，成功后替换当前 app；资源或签名失败时保留先前构建。

界面验收使用临时 `ARC_REPLICA_STATE`。真实配置继承验收禁用网站加载并核对原来源。普通开发若要避免自动继承本机配置，可设置该变量后启动可执行文件。个人配置正文不得存进测试夹具。`analysis/` 中的核心 UI 报告记录阶段状态、构建指纹、断言和合成夹具的观察结果。

重建后重新运行对应界面验收再交付，报告绑定程序 SHA。纯目录整理不要求再次触发系统钥匙串；原生宿主验证遵循 [NATIVE-RUNTIME](../analysis/NATIVE-RUNTIME.md)。

## 目录约定

`source/` 存独立实现与单元检查，`tools/` 存开发和分析工具，`docs/` 存开发指南，`analysis/` 存可复核证据，`skills/` 存本项目的工作方法。`.build/`、`.tools/`、个人 Profile 和交付 zip 不作为业务依赖加入 Package.swift。

依赖来源、版本和许可边界见 [DEPENDENCIES](DEPENDENCIES.md)。Swift 源码与已有独立实现一起适用 [MIT](../source/LICENSE)，样本分析说明沿用 [NOTICE](../NOTICE)。
