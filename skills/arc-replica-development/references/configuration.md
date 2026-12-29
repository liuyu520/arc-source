# 配置继承与私有副本

完整格式见 [ARC-CONFIGURATION](../../../analysis/ARC-CONFIGURATION.md)，独立模式见 [INDEPENDENT-PROFILE](../../../analysis/INDEPENDENT-PROFILE.md)。需要显式启用跟随或修改合并器时再读 [ARC-FOLLOW](../../../analysis/ARC-FOLLOW.md)；该文保留了旧版行为，开头的独立模式说明优先。

## 复用入口

| 职责 | 现有实现 |
| --- | --- |
| 领域状态和会话保存 | [BrowserState.swift](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) 与 [StateRepository.swift](../../../source/Sources/ArcReplicaCore/Persistence/StateRepository.swift) |
| 通用原始 JSON 与未知字段 | [JSONValue.swift](../../../source/Sources/ArcReplicaCore/Serialization/JSONValue.swift) |
| 原 ID、分屏及未知节点模型 | [ArcConfiguration.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfiguration.swift) |
| 当前原 Arc 配置读取和结构验证 | [ArcConfigurationImporter.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfigurationImporter.swift)、[ArcConfigurationVerifier.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfigurationVerifier.swift) |
| 运行期间的后台读取、指纹及一致性校验 | [ArcConfigurationReader.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfigurationReader.swift)；原 `readVerifiedState` 异步入口委托给同一服务 |
| 启动迁移、重新导入、模式切换 | [ArcConfigurationPolicy.swift](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift) |
| 用户显式开启后的三方合并 | [ArcConfigurationFollow.swift](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationFollow.swift) |
| 来源定位与离线归档 | [ArcSourceLocator.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcSourceLocator.swift)、[ArcOfflineBundle.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcOfflineBundle.swift) |
| 私有 Chromium 刷新与解密读取 | [ArcChromiumSnapshot.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcChromiumSnapshot.swift)、[ArcChromiumReader.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcChromiumReader.swift) |
| 历史、登录、Cookie、图标、扩展、Boost 补齐 | [ArcOfflineImport.swift](../../../source/Sources/ArcReplicaKit/State/ArcOfflineImport.swift) |

原来源是 `~/Library/Application Support/Arc` 与 `~/Library/Preferences/company.thebrowser.Browser.plist`。复刻版会话是 `~/Library/Application Support/ArcReplica/session.json`，备份在同目录的 `Backups/`。沿用受限权限和覆盖前备份；已经继承的会话应保留本机修改，手动重新继承也保留用户选择的配置模式。

## 来源定位与离线归档

`Arc.app` 和 Arc 服务下线后，来源顺序由 [ArcSourceLocator.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcSourceLocator.swift) 决定：`ARC_REPLICA_ARC_SOURCE` 环境变量 → 实时 `~/Library/Application Support/Arc` → 私有归档 `~/Library/Application Support/ArcReplica/OriginalArcSupport`。`ArcConfigurationImporter.defaultDirectory`、跟随读取和设置页都走它；新增来源判断时复用，不要另写路径。

[ArcOfflineBundle.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcOfflineBundle.swift) 复制 `Storable*` 文档和图标缓存到私有归档（清单 + 指纹，文件 `0600`），只排除由 `clone_arc_profile.py` 管理的 `User Data`。复制前后核对指纹；来源变化就放弃。

[ArcChromiumSnapshot.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcChromiumSnapshot.swift) 是 `clone_arc_profile.py` 之外的“刷新现有副本”入口，只覆盖实际读取的字段。原 Arc 运行时拒绝刷新，因为复制的数据库可能缺 WAL。

## 私有数据的补齐

[ArcOfflineImport.swift](../../../source/Sources/ArcReplicaKit/State/ArcOfflineImport.swift) 从私有副本补齐历史、登录、Cookie、图标、扩展和 Boost：首次正常启动自动跑一次，设置页可手动重跑，重复运行按 URL、站点/用户名去重。

- 解密统一走 [ArcChromiumReader.swift](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcChromiumReader.swift)：钥匙串 `Arc Safe Storage` → PBKDF2-SHA1(1003, `saltysalt`) → AES-128-CBC。`ARC_REPLICA_SKIP_KEYCHAIN=1` 跳过授权，用于无人值守检查。
- 密码写入 `CredentialVault`，Cookie 写入对应 Profile 的 `WKWebsiteDataStore`；不上传。
- 原图标缓存按 `MD5(itemID)` 命名，`FaviconRepository.data(forArcID:archived:)` 读到后写进会话图标字段，删掉原缓存仍有图标。
- Boost 在 `Local Storage/leveldb`。`ArcLevelDBReader.pairs` 给出键和值。`ArcBoostReader` 优先收键里含 `boost`（不区分大小写）且值同时有 `hostPattern` 和非空 `css` 的行；同形但不在 Boost 命名空间的 JSON 只在没有带名记录时整体回退收下。缺 `hostPattern` 的行总是跳过。`isActive` 只有显式 `false` 才停用。有带名匹配却一行都没收下时，`unreadable` 置 1；目录不存在则是 0。导入只看 `records`，不读 `unreadable`。图标从 `../BoostsImageCache` 按文件名匹配（先整名，再唯一后缀），匹配不唯一就不附加。`StorableBoostsData.json` 在导入文档列表里，还原不读它。
- `ArcLevelDBReader` 只读 `.ldb` 和 `.log`。句柄长度只含载荷；下一字节是 codec（`0` 原文，`1` Snappy，其他跳过），后面还有 4 字节 CRC，越界判断是 `offset + size + 5`。不要把 CRC 算进句柄长度，也不要假定每块都是 Snappy。条目区没有可读的 restart 计数，`entriesEnd` 走到第一条会越界的记录为止。日志 batch 里 tag `1` 才是写入，tag `0` 是删除。未知或损坏的块跳过，不猜格式。
- 首次启动的补齐判据是 `arcImportHasOfflineData`，计入哪些记录见[离线接管](offline-takeover.md#已接入的行为)。不是只看 `offlineArchiveAt`；归档成功但计入的阶段都跳过时，下次仍会重试。
- `ARC_REPLICA_ARC_SOURCE` 指定的来源也会被归档，测试副本可以跑完整流程。原 Arc 正在运行时会重写 `Storable*.json`，此时复制放弃并由 `make offline-checks` 记录 `live_support_unchanged: false` 加跳过原因，而不是判失败。

## 内部地址与原生框架

`arc://password-manager/...`、`arc://extensions/` 等页面原本由服务端渲染。有专用页的地址改 [ArcInternalScheme.swift](../../../source/Sources/ArcReplicaCore/Navigation/ArcInternalScheme.swift) 的映射表；其余 `arc://` 落到 `.unmapped`，由 [ArcInternalPage.swift](../../../source/Sources/ArcReplicaKit/UI/Components/ArcInternalPage.swift) 本地占位，地址栏保留原地址，不再当搜索词。`WebController.createWebViewWith` 对 `http` / `https` / `arc` 调用 `open`。`NativeBrowserEngine.permits` 用 `ArcInternalScheme.isInternal` 放行全部 `arc://`。这些页面不需要网络。占位页不是原服务端页面。

原生内核不再依赖 `/Applications/Arc.app`：`NativeBrowserEngine.defaultFrameworkPath()` 按 `ARC_CORE_FRAMEWORK` → 私有副本 → 包内 `Contents/Frameworks` → 原 Arc 包查找。`make native-framework` 把框架留一份到 `~/Library/Application Support/ArcReplica/Native`，来源可用 `ARC_REPLICA_FRAMEWORK` 指向交付包副本。`make build` 用 `source_framework()` 按同一顺序解析后复制进包，并先对框架做 ad-hoc 签名。没有副本时 WebKit 应用仍能编出，实验入口没有框架；新机器没有原应用时设 `ARC_REPLICA_FRAMEWORK` 即可构建完整包。

验收用 `make offline-checks`（真实钥匙串、临时会话）；`make core-checks` 覆盖合成 LevelDB 与 Cookie 夹具。完成度、报告文件名和 SHA 对照见[离线接管与完成度](offline-takeover.md)。导入成功不等于远端站点仍认 Cookie，两者分开报告。

创建覆盖前快照使用 `StateRepository.saveSnapshot(_:reason:)`；它复用完整会话校验、原子写和 `0600` 权限，独立名称避免同秒覆盖。模块或品牌重构仍保留现有 Codable 字段、原 ID 映射与 Profile 身份。

只读核对当前来源：

```sh
cd source
swift run -j 4 ArcConfigTool
```

`ArcConfigTool --source /path/to/Arc` 支持备份来源。默认只输出计数与核对结果；`--state-output` 会保存包含个人配置的完整会话，仅在任务需要时写入私有目录，不能写入项目或原 Arc 目录。

## 后台读取与迟到结果

运行中的手动重新继承与显式跟随使用 `ArcConfigurationReader` 的串行后台队列，内部仍调用同一导入器与验证器。Timer 只发起请求，文件读取、哈希、完整解码与校验留在后台。首次启动的会话读取/迁移仍同步执行，工作区三方合并仍在主线程；优化这两处需各自验证，不能从后台读取推断它们也已异步化。

- 监视范围由导入器已知文档与参考指纹共同决定，包含先前不存在的可选文档。只遍历上次成功导入的文件会漏掉后来新增的快捷键、路由或恢复配置。
- 读取前后核对来源指纹，并核对导入内容的指纹。`sourceChangedDuringRead` 保留当前状态，轮询稍后重试；手动继承提示重试。`unchanged` 跳过解码与合并，待处理冲突用 `pendingIncoming` 的指纹避免重复写入。
- 每个 Store 同时只保留一次跟随读取。本地编辑在读取期间继续；完成后把来源快照与**最新**本地状态合并，避免覆盖等待期间的修改。本机窗口字段的保留规则见[实时同步与本机浏览位置](#实时同步与本机浏览位置)。
- 沿用 `BrowserStore.invalidateConfigurationWork()` 的请求代次和取消标志。关闭跟随、手动继承、冲突解决、dispose、退出都会使旧请求失效；每个 await 后核对代次及生命周期，迟到错误也不回写。已经开始的文件读取可以结束，退出保存不等待它。
- 手动继承先完成验证和现有快照备份，再校验准备应用的新状态，最后释放旧渲染器并替换会话。沿用 `ArcConfigurationPolicy.prepareImport(...preserving:)` 保留独立历史、下载、Boost 和相关 Profile，保持已确认的模式。

验证复用 [ArcFollowUIRunner.swift](../../../source/Sources/ArcReplicaKit/Diagnostics/ArcFollowUIRunner.swift) 与 `python3 tools/validate_arc_follow.py`。该入口已有合成来源和可阻塞队列夹具，覆盖读取中编辑、可选文件增删、关闭跟随、继承前备份、释放及退出快照；扩展这些行为断言，无需复制个人配置或新建并行运行器。

## 实时同步与本机浏览位置

「设置 → 原版 Arc → 与原版 Arc 实时同步」读取 `state.isArcFollowEnabled`，写入走 `BrowserStore.setArcFollow(_:)`。开启时立即检查一次，之后每 5 分钟检查一次。调整频率时改 `BrowserStore.arcFollowIntervalMinutes`，设置文案和计时器共用这个值。关闭会停掉计时器并使在途读取失效，再开启时按上次同步基线合并。重启、手动重新继承及采用云端会话都应保留本机选择。[设置开关](../../../source/Sources/ArcReplicaKit/Features/Settings/SettingsView.swift) · [BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)

「立即检查」与定时检查共用 `pullArcConfiguration()` 的指纹判断和在途请求保护。验收时记录计时器的 `fireDate`，修改合成来源后点击按钮，确认更改立即生效且下次轮询时间相同。再次点击，应显示「本次检查没有新变化。」且 `lastPulledAt` 保持原值。若读取期间来源正在写入，应提示稍后再检查。[手动检查用例](../../../source/Sources/ArcReplicaKit/Diagnostics/ArcFollowUIRunner.swift)

排查跳转时，分别核对 Space 顺序和当前 Space ID。例如基线与 Replica 都停在 A，原版切到 B 后，导入器把 `StorableWindows.json` 的 `lastFocusedSpaceID` 映射为来源的 `currentSpaceID`。旧合并器发现本地快照等于基线，就在根节点整份采用来源。即使 A 仍存在，下一次轮询也会把 Replica 切到 B。[配置导入](../../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfigurationImporter.swift)

维护三方合并时，在 `ArcConfigurationFollow.merge` 内复用 `replicaWindow` 判断窗口字段。`ArcWorkspaceSnapshot.applying` 在套用工作区数据后保留本机窗口和已有 Space、文件夹的折叠状态，整份采用来源记录时同样适用。窗口字段取本机值，包括表示单窗格的 `secondaryTabID == nil`。Space 排序和标签改名仍按原规则合并。若当前 Space 确实已被删除，沿用现有的选择修复逻辑。[三方合并与窗口字段](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationFollow.swift)

回归复用双 Space 合成夹具。本机留在 A，经设置关闭同步，让来源切到 B、调换顺序并改标签标题。确认旧计时器已失效，本机保留原顺序和标题。再打开开关，确认新顺序和标题生效，同时当前 Space 和选中标签仍是原来的 ID。模型层另有“原版打开分屏、本机保持单窗格”的用例。模型检查用 `make core-checks`，设置开关用 `python3 tools/validate_arc_follow.py`。[模型检查](../../../source/Tests/ArcReplicaCoreTests/ArcFollowChecks.swift) · [设置开关夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/ArcFollowUIRunner.swift)

### 同步冲突与网页草稿

- **标签改名冲突。** 首次合并已应用互不冲突的修改。用户选择「采用原 Arc 的冲突项」时，从最新本机状态出发，只套用已记录的 `ArcFollowConflict.path`。用另一个标签验证这个边界：在冲突等待期间修改它，即使改回旧基线值，处理冲突后也应保留这次编辑。[模型用例](../../../source/Tests/ArcReplicaCoreTests/ArcFollowChecks.swift)
- **层级或引用冲突。** `workspace-dependencies` 表示合并未通过校验，整个工作区仍保留本机版本。选择采用原 Arc 时，若需重放来源的容器删除，复用 `deleteSpace`、`deleteFolder` 和 `dissolveGroup` 的归属规则，再次校验。仍无法得到有效层级时，保留待处理冲突。[冲突合并](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationFollow.swift)
- **网页草稿。** 两个冲突按钮都走 `resolveArcFollow(_:)` 备份会话，再复用定时同步的 `applyFollowedWorkspace`。先用 `trimControllers()` 清理已删除或 Profile 不匹配的标签控制器。对保留的网页，URL 改变才调用 `load`，URL 相同时沿用 `synchronizeWebsiteSpace()` 核对站点隔离。[工作区应用逻辑](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)

运行 `make build` 后，用 `python3 tools/validate_arc_follow.py` 验证两个设置按钮。在本机当前页输入未提交的草稿，让来源切到另一个 Space 并制造标签改名冲突。分别选择采用原 Arc 和保留复刻版，核对标题、当前 Space、选中标签、控制器身份，以及网页表单里实际读到的草稿文字。[设置与网页夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/ArcFollowUIRunner.swift)

## 侧栏自己收起

用户看到的是：左侧标签导航明明展开着，打开页面之后自己收起。⌘S 是「显示/隐藏侧边栏」，用来再打开它，不等于用户按了关闭。先分清是哪一条路径，不要改登录，也不要因为本机会话开着跟随就改回独立模式。项目默认仍是独立保存；只有用户明确要求时才改 `ArcConfigurationMode`。

- **跟随合并写回了来源的窗口模式。** 打开开关时立即读取配置，之后每 5 分钟通过 `pullArcConfiguration` 检查一次，来源有变化时调用 `ArcConfigurationFollow.merge`。导入把 `sidebarMode` 的 `hidden` 和 `noChrome` 记成 `sidebarVisible == false`。旧规则是「本机值还等于基线，就采用 Arc 的新值」，于是基线仍是展开、来源已是 `noChrome` 时，下一次合并会把侧栏关掉。打开页面只是把会话标脏，关闭发生在随后的合并，不会留下 `command toggleSidebar`。
- 侧栏可见性、宽度、固定区和文件夹的折叠状态都按[本机窗口字段规则](#实时同步与本机浏览位置)合并。手动重新继承会按导入器写入一次窗口模式。
- **按住快捷键被连发。** 崩溃日志 `~/Library/Logs/Arc Replica/Crashes/session-*.log` 里的 `command toggleSidebar` 表示 `perform` 真的执行了，常是用户在把侧栏重新打开。按住 ⌘S 时系统会重复派发；开关类命令必须忽略属于该快捷键的 `isARepeat`。集合在 `BrowserStore.flapsOnKeyRepeat`：侧栏、分屏、分屏方向、Tab 标记、静音、迷你播放条。放大和切换标签仍允许连发。判断时只比较 ⌘⇧⌥⌃，不要把 Caps Lock 算进掩码。点击工具栏不走连发。
- **核对时不要抄出会话正文。** 只比较 `sidebarVisible`、`arcFollow.baseline` 里的同一字段、`pendingIncoming` 里的同一字段，以及来源窗口的 `sidebarMode`。不要打印 URL、标题或标签列表。基线是展开、当前是关闭、待合并来源是关闭，就是跟随写回，不是页面脚本。
- **验收。** 模型用例在 [ArcFollowChecks.swift](../../../source/Tests/ArcReplicaCoreTests/ArcFollowChecks.swift)：`Arc follow does not close a sidebar that still matches the baseline` 和 `Explicit Arc conflict resolution preserves all local sidebar settings`。跑 `make core-checks`。这不证明已安装的应用已换上新逻辑；安装版仍收起时按[源码安装](source-installation.md)对照构建指纹。

## 解析时保留的契约

- 以 `StorableSidebar.json` 的 `sidebar/global` 为当前侧栏。旧 `sidebarSyncState` 或 Firebase 缓存项目列表不能替代它；Space 顺序可能来自 `firebaseSyncState.syncData.orderedSpaceIDs.value`。
- Swift Codable 字典可能是 `[key, value, key, value]` 交错数组，key 还可能是枚举对象。兼容 `containerIDs`、`newContainerIDs` 与按 Profile 归属的 Favorites。
- 保留 `childrenIds`、`parentID` 的混合顺序和层级。文件夹、标签、分屏、Easel 不能按类型重新排序或只导出为平面书签。
- 合法 UUID 保持原值；保留字符串 ID 使用 `ArcIdentity.uuid` 的确定性映射，同时保存原 `arcID`。不要丢弃 `thebrowser.company.defaultPersonalSpaceID` 一类节点。
- 日期按 Apple 2001 参考日期解释。区分固定快捷项的 `savedURL` 与网页当前地址；重定向和异步网页标题不能覆盖用户自定义或导入的固定标题。
- 图标兼容 `icon`、`symbol`、整数 `emoji`、Unicode `emoji_v2`，以及本复刻版写入的纯色 `color`（可带 `shape: circle`）；窗口数据决定文件夹展开、当前 Space、选中项映射和侧栏宽度。
- 未实现的 Easel、未知节点和偏好保存在 `arcImport.rawDocuments/rawPreferences`。保留数据不代表具备编辑器或对应运行行为；Chromium tab ID 也不是 WebKit 句柄。

核对完整图结构、ID、顺序、Profile、焦点和原来源指纹。继承后的 Today 标签沿用导入器的活动时间处理，避免立即被旧时间戳触发归档。新增兼容逻辑扩展合成夹具，不复制个人配置为测试文件。

## Profile 自动归档

「设置 → Profile 设置 → 标签页自动归档时间」编辑的是 `selectedProfileID` 对应的 Profile，同一 Profile 的 Spaces 共用该值。有效间隔由 `archiveAfterHours(for:)` 依次取本 Profile 的覆盖值、默认 Profile 的值、12 小时。`nil` 表示跟随默认，`0` 表示永不。24 小时是用户可选的时长。导入值即使不在常用列表中，也要能显示并保留。[ProfileSettings.swift](../../../source/Sources/ArcReplicaKit/Features/Settings/ProfileSettings.swift) · [BrowserState.swift](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)

- **预览和应用。** 设置预览与 `BrowserStore.applyArchiveInterval` 都调用 `archiveIntervalCandidates`，后者仅检查有效间隔发生变化的 Profile，包括继承默认值的 Profile。应用时重新计算，再用 `archiveTabs` 归档。启动和定时检查通过 `autoArchive` 复用同一个 `tabsDueForArchive`。它从最近使用和导入两者中较晚的时间起算，只处理 Today 标签，并用 `presentedTabIDs` 保护当前显示的窗格。[归档候选](../../../source/Sources/ArcReplicaCore/Domain/ArchiveIntervalUndo.swift) · [归档模型](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)
- **撤销和容量。** Store 的 `archiveUndos` 以发起设置变更的 Profile ID 为键。撤销时用 `undoArchiveInterval(for:)` 将批次合回当前会话。容量处理按 `ArchiveIntervalUndo.contains(archiveID:)` 检查所有待撤销批次的归档记录 ID。记录仍可撤销时允许暂时超过 1,000 条，实际裁掉旧历史前沿用 `before-archive-rollover` 快照。[BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) · [ArchiveIntervalUndo](../../../source/Sources/ArcReplicaCore/Domain/ArchiveIntervalUndo.swift)
- **验收。** `make core-checks` 覆盖间隔继承、到期边界、分屏保护和撤销。对打包应用运行 `make runtime-checks`，经设置入口归档 1,001 个合成标签，再更改另一 Profile 的设置、另关一个标签、手动恢复批内一个，最后撤销。核对其余 1,000 个原标签 ID、手动恢复得到的新 ID、随后关闭的标签、原归档历史以及原间隔。只数标签总量会漏掉重复恢复。[模型检查](../../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift) · [RuntimeUIRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

## Chromium 独立副本

仅在任务涉及原内核或原登录态时处理这层。正式 WebKit 应用不能直接使用 Chromium Cookie、密码与扩展。

复用 [clone_arc_profile.py](../../../tools/clone_arc_profile.py)：来源是 `Arc/User Data`，默认目标是 `~/Library/Application Support/ArcReplica/Chromium/User Data`，来源清单在目标父目录 `ProfileImport.json`。

```sh
python3 tools/clone_arc_profile.py
```

复制需要原 Arc 已退出且 Profile 没有活进程持有；保留用户未保存工作，让用户完成必要的退出操作。默认再次运行复用已有副本并保留其后续修改；只有明确要求重新继承时才用 `--refresh`，工具会先备份旧副本。

沿用现有暂存复制、关键文件指纹、复制后只读 SQLite `quick_check` 与来源前后对照。仅排除工具列出的顶层进程 IPC 项，不把扩展数据当缓存删除。未知符号链接、非普通文件、来源变化或路径重叠应先查原因，不能通过移除校验强行继续。真实网站存储可能含明文令牌，不能假定整个副本都已加密。

对应检查：模型与解析用 `ArcCoreChecks`，配置界面用 `tools/validate_arc_import.py`，模式迁移或合并用 `tools/validate_arc_follow.py`，复制器用 `tools/check_profile_clone.py`。具体命令见[验收参考](analysis-and-delivery.md)。
