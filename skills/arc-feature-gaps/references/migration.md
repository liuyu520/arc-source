# 缺口迁移约定

清单正文在 [docs/ARC-FEATURE-GAPS.md](../../../docs/ARC-FEATURE-GAPS.md)。这里只保留会改变实现决策的边界。

## 证据与完成报告

固定三处证据，不另采样本：

- `analysis/swift-types.json`：模块名、类型和字段。
- `analysis/source-paths.json`：内嵌源文件路径，用来确认模块存在。
- 原版可执行文件字符串：用户可见文案。

报告时分开写“原字段已保留”“运行行为已实现”“检查已通过”。Easel 正文、Arc Max、Live Calendar 依赖原版账号或云文档；本机 `StorableARCDocuments` 为空时，不能把保留的侧栏占位说成已迁移正文。

## 入口

| 需要 | 扩展 |
| --- | --- |
| 菜单、命令栏、快捷键 | `BrowserCommandID` 与 `BrowserCommands.definitions` |
| 设置 | `SettingsView` 的 Section，沿用现有 Profile / Boost / 分流写法 |
| `arc://` 页面 | `ArcInternalPage`；未知地址继续留在本地占位页 |
| 只读原配置 | `arcImport.rawDocuments`，不另建解析器 |

快捷键编辑器用 `BrowserCommandDefinition.effectiveShortcut` 回显所选命令的按键和修饰键。它先读 `replicaKeyBindings`，再读导入的 `StorableKeyBindings.json`。两边共用 `userOverrides` 格式。留空保存会写入 `state.unset` 并停用快捷键。`BrowserStore.setShortcut` 负责保存并通知主菜单更新。

## 已接入的入口

改这些能力时扩展下表，不要再新建一套菜单、设置页或规则存储。

| 能力 | 扩展这里 |
| --- | --- |
| 内容拦截 | `ContentRuleCenter` 按 Profile 编译。首次导航和替换 WebView 都先准备规则，编译返回时重新读取开关。 |
| 清除浏览数据 | `BrowserState.clearHistory` 与 `BrowserStore.clearBrowsingData`。按用户选择清理该 Profile 及其 Space 的存储，删除 Cookie 前等待续期写入完成。 |
| 私密窗口 | `LittleWindowCoordinator` 创建私密页面。WebKit 子窗口继承来源的临时存储，下载由 `DownloadCoordinator` 管理到结束。 |
| 命令栏历史 | 命令栏与资料库共用 `BrowserStore.historyEntries`。命令栏按当前 Profile 查询，排除已显示的标签，在取满候选前按 URL 去重。 |
| 站点搜索 | `SiteSearchTabCatcher` 在命令栏输入框的 `NSTextFieldDelegate` 内处理 Tab，用户可接着输入搜索词。默认搜索沿用 Profile 模板。 |
| 截图 | `WKWebView.takeSnapshot(with:)`。参数标签是 `with:`。复制、保存和标注都走现有命令 |
| 空间背景 | 预设与十六进制输入共用 `BrowserStore.setSpaceBackground`，同步更新 `Space.color` 和 `arcTheme`。预设列表为当前的自定义色保留选中项。 |
| 本地降级 | Today「整理」走 `TidyTabTitles`。悬停卡片、`LiveFolderRule`、播放条、`TrayFile`、`LocalNote`、`LocalCanvas`、Boost 的 `javascript`、下载目录、`InstantLink`、`PageAnswer`、书签文件、默认浏览器确认、`SystemTranslation`。文件页可以打开暂存截图，不读取文稿或桌面 |

## 系统接口

- `WKContentRuleListStore.default()` 按 Profile 编译。换掉 `WKWebView` 后要清掉已安装规则再装一次，否则新页面没有规则。
- 私密窗口不要调用按 Space 持久化的 `websiteDataStore`。
- `clearWebsiteData` 通过现存 Space、归档标签和下载记录定位旧版隔离存储。新建或重新打开命名存储时，`websiteDataStore(profileID:spaceID:)` 在本机记录其所属 Profile，Space 删除后也能清理。旧版已删尽归属线索的存储无法从散列标识反推 Profile。
- `takeSnapshot(with:)` 的参数标签是 `with:`，不是 `configuration:`。
- 播放指示仍用 `playingTabIDs`。逐标签音量写 `BrowserTab.mediaVolume`，由页面脚本设置 `HTMLMediaElement.volume`。不要调用 `_setMediaVolumeForTesting:`。macOS 的 `WKWebViewConfiguration` 没有 `allowsPictureInPictureMediaPlayback`，播放条不能当成画中画。
- 页内问答只用 `PageAnswer` 摘页面原文。局部截图先 `takeSnapshot(with:)`，再按拖出的区域裁切。本地画布存在 `LocalCanvas`（`arc://canvas/`），不读取 Easel 云端正文。
- `InstantLink` 的航班和图片是公开搜索页。航班匹配时不要再把它当成地图路线。航班不订票，图片搜索不下载文件。
- 本机 SDK 里 `TranslationSession` 的公开构造 `init(installedSource:target:)` 从 macOS 26 起可用。部署目标是 14，调用必须放在可用性判断里。不要把类型存在写成 macOS 15 就能构造。

## 不要重做

- 静音与播放指示：`BrowserTab.muted` 持久化，`playingTabIDs` 只在运行时。音频验收用真实媒体夹具。
- 复制为 Markdown：`.copyMarkdownLink`。转义和不完整网址的规则已在侧栏复制链接说明里。
- 命令栏现有的标签复用、快速回车和分屏焦点。历史候选是追加，不替换“打开已有标签”。
- 上表已有的命令和设置。笔记保持文本；`LocalCanvas` 不是云端 Easel。书签导入只读用户选中的文件，不申请全磁盘权限，也不读钥匙串。
- `GapProbeServer` 的一张图片使用能匹配内置规则的查询串，两张图片的请求都指向同一个回环服务。

## 验收

夹具用合成数据或临时会话。文档或技能改动只核对链接和命令是否存在，不打开个人 Profile 或钥匙串。功能改动按现有 `make check` / `runtime-checks` 中与改动对应的入口验证，不用 mock 代替真实页面、真实截图或真实资源请求。

用 `tools/validate.py` 验证普通标签首航、编译期间关闭拦截和真实媒体。用 `tools/validate_runtime.py` 验证私密子窗口及下载、截图导出像素、命令栏键盘操作、设置保存后的菜单派发和工作区重绘。跨重启的 Cookie、缓存与 Profile 隔离走 `tools/validate_cookie_lifetime.py`。[迁移回归审查](regression-review.md)
