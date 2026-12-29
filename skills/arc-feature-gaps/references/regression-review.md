# 功能迁移提交的回归审查

审查 Git 提交时记录日期、时区、基线和截止提交。工作区同时有开发改动时，可将目标提交用 `git archive` 展开到临时目录，在那里构建和运行检查。给每个发现写清用户操作、可观察后果、证据来自源码还是实测，以及最小的复用入口。

## 窗口、Profile 与网站数据

| 场景 | 追踪入口与验收 |
| --- | --- |
| 私密窗口打开子页面或下载 | 从 `LittleWindowCoordinator`、`makePrivateController` 追到 WebKit 创建新窗口的委托和 `DownloadCoordinator.adopt`。子页面应继承来源会话的临时存储。沿用本地链接和下载夹具，检查普通工作区的标签、历史以及下载记录中的来源 URL。保留用户主动选择「移入 Space」的独立语义。 |
| 清除一个 Profile 的浏览数据 | 设置与命令共用 `BrowserStore.clearBrowsingData`。设置按钮先按勾选项确认，菜单仍一次清除历史、Cookie 和缓存；确认框的呈现和自动化点法见[资料库设置里的删除确认](../../arc-replica-development/references/runtime-and-performance.md#资料库设置里的删除确认)。通过 `websiteDataStore(profileID:spaceID:)` 映射 Space，复用 `ProfileCookieLifetime.whileRenewalPaused` 等待在途写入。`CookieLifetimeCheck` 用 HTTP 响应给两个 Profile 和待删除的 Space 写入持久 Cookie。重启后先核对原值，再从设置清除目标 Profile，分别读回普通存储、隔离存储和对照 Profile。只清缓存时另查 Cache Storage 的响应和仍然存在的 Cookie。 |
| 开启拦截后立即打开页面，或在规则编译期间关闭开关 | `IntegrationRunner` 使用 `GapProbeServer` 的两张本地图片。经 Profile 开关触发 `ContentRuleCenter.prepare`，核对首个导航的请求记录及图片宽度。编译期间新建、替换和关闭的页面要按回调时的开关及 WebView 身份处理，再用同一夹具核对关闭开关后的放行。 |

## 重新继承、删除与保存

- **重新继承。** 在同一 Profile 建立本地笔记、画布、暂存截图、快捷键和站点搜索，再调用 `ArcConfigurationPolicy.prepareImport(_:mode:preserving:)`。沿用它保留历史和下载归属的逻辑，按稳定 ID 合并仍有宿主的配置。读回新会话，核对正文、笔画、拦截开关及截图文件能否实际打开。覆盖前备份是单独的恢复路径。[导入策略](../../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift)
- **删除实时文件夹。** 在 `FeatureGapChecks` 中给文件夹挂上 `LiveFolderRule`，分别调用 `deleteFolder`、`deleteSpace` 后执行 `validate()`。在现有删除操作内清理随宿主失效的规则，保留其他文件夹的规则和「删除文件夹，保留内容」的原有语义。[模型用例](../../../source/Tests/ArcReplicaCoreTests/FeatureGapChecks.swift)
- **保存画布。** 让编辑器和 `BrowserState.validate()` 共用笔画与采样点上限。用一次长拖动和多次短笔画分别验证，检查保存后重新打开的图形。可以在写入前对长笔画采样并保留首尾点。达到笔数上限时应在用户继续绘制前给出反馈。[画布编辑器](../../../source/Sources/ArcReplicaKit/Features/Workspace/FeatureGapOverlays.swift) · [会话校验](../../../source/Sources/ArcReplicaCore/Domain/BrowserState+Validation.swift)

## 标签静音与音量

复用 `IntegrationRunner` 的媒体夹具，先让网站自己把视频设为静音、音量 25%，再触发普通标签的导航完成同步。核对网站原值，随后执行标签静音、插入第二个媒体元素、解除静音。分别记录原元素和新增元素的状态。沿用 `BrowserTab` 保存用户覆盖，`playingTabIDs` 提供运行时播放指示。原生调用签名见[标签静音与播放指示](../../arc-replica-development/references/runtime-and-performance.md#标签静音与播放指示)。

## 命令栏与截图

- **Tab 与窗口焦点。** 沿用 `SiteSearchTabCatcher` 的字段委托，核对 `currentEditor()` 与命令所属输入框。需要处理窗口级快捷键时，再沿用 Type Travel 的 `event.window` 判断和 `KeyboardFocus`。在 `RuntimeUIRunner` 中依次确认取得焦点、发出 Tab、输入搜索词、回车后的目标 URL，再检查 Little 窗口里的 Tab。日志显示 `editing: false` 时，先查窗口激活与 first responder，再确认事件是否送达按键处理器。
- **历史候选。** 命令栏与资料库共用 `BrowserStore.historyEntries` 与 `HistorySearchIndex` 缓存，沿用当前 Profile、已有标签优先以及 URL 去重规则。比较优化前后时，用同一批合成历史连续输入多个前缀，核对候选内容、顺序和累计耗时，计入首次建索引的成本。[资料库查询入口](../../../source/Sources/ArcReplicaKit/Features/Library/HistoryView.swift)
- **裁切与标注。** 在 `SnapshotAnnotator` 里按等比缩放后的图片实际显示矩形换算坐标，让裁切和笔迹导出共用该变换。用带已知色块的竖图和宽图覆盖留白及上下坐标翻转，从导出的图片核对选区边缘和笔迹位置。

## 设置页的快捷键与 Space 配色

复用 `RuntimeUIRunner.checkLiveSettings`。在设置面板按辅助功能标签找到控件，选择器用 `choose`，文本框用 `enterText`。后者聚焦目标字段，再经 AppKit 字段编辑器输入。仅设置控件的辅助功能值时，显示文字可能已变，SwiftUI 绑定仍是旧值。[设置页夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)

- **快捷键。** 选主菜单中确实存在的命令，例如「显示/隐藏侧边栏」。先检查编辑器回显原键，在设置面板仍打开时检查菜单项的新键及修饰键。点「完成」后用 `performCommandKey` 向主菜单分别派发旧键和新键，观察侧栏是否切换。最后从磁盘读回绑定。
- **Space 配色。** 在同一个窗口依次选预设、输入自定义色，检查选择器的当前项和工作区右侧留白。复用 `windowBackground` 取像素，将预期 sRGB 转成该窗口所在屏幕的色彩空间再比对。切到另一个 Space 核对其原色，再切回核对自定义色，最后从会话读回 `Space.color` 和 `arcTheme`。

## 解释验收结果

窗口检查用 `python3 tools/validate_runtime.py`，WebKit 集成检查用 `python3 tools/validate.py`。集成检查偶发中断时，保留首份 JSON 和日志，记录异常前最后通过的步骤。普通启动和 `--foreground` 使用同名报告，比较前先另存，并核对两轮的 `executable_path` 和 `executable_sha256`。修正夹具后用原先中断的启动方式复验。双标签登录在重定向附近中断时，检查表单提交与下一次导航的先后顺序。[运行器](../../../tools/arcdev/validation.py) · [多标签登录夹具](../../arc-replica-development/references/credentials-and-passkeys.md#多标签保存提示与账号选择)
