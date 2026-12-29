# 原 Arc 工作区配置复用（0.2.0）

本轮按“完整继承现有配置，之后独立保存”实施。源文件从本机 `~/Library/Application Support/Arc` 读取，原偏好来自 `~/Library/Preferences/company.thebrowser.Browser.plist`。普通启动时，尚未继承 Arc 的旧复刻版会话会先备份，再自动继承；已有导入记录的会话继续使用用户在复刻版中的修改。设置中的“重新继承原 Arc 配置”可以再次读取源配置，并在覆盖复刻版前保存备份。

**这不是两套浏览器同时写同一份 Profile。** 本次没有实现双向同步；同一份 Chromium 用户数据也不能由 WebKit 直接打开。

## 本机核对结果

原侧栏包含 158 个节点：136 个网页标签、10 个文件夹、1 个分屏组、4 个 Easel 项目、7 个内部容器。分布于 3 个 Spaces，归属 1 个 Profile；另有 9 个归档标签。136 个标签中包含 127 个 HTTPS、8 个 HTTP 和 1 个本地文件 URL。

所有原侧栏节点均被访问和保留，没有使用截断列表、书签导出或抽样导入。验证结果见 `arc-import-validation.json`；界面、菜单快捷键、原始分屏挂载与私有会话保存的实际验证见 `arc-import-ui-checks.json`。这些报告只有计数和断言，不包含个人站点名称、URL 或原始配置正文。

## 映射范围

| Arc 文件/字段 | 复刻版处理 |
| --- | --- |
| `StorableSidebar.json` 的 global 容器 | 完整读取当前本地侧栏；不把旧 CloudKit/Firebase 同步快照当作当前标签列表 |
| `spaces` 与 `orderedSpaceIDs` | 按原排序创建 Spaces，保留原始 ID、标题、Profile、图标及完整主题数据 |
| `containerIDs / newContainerIDs` | 识别固定、Today 和每 Profile 的 Favorites 容器 |
| `childrenIds / parentID` | 递归还原嵌套文件夹、混合排列和分屏成员；不把所有文件夹提前到列表顶端 |
| `SidebarTab` | 保留原始 ID、网址、固定网址、自定义标题、自定义图标/emoji、上次活动时间及静音字段 |
| `splitView` | 保留组 ID、成员顺序、方向、比例、焦点；源配置中的分屏以一个侧栏条目显示 |
| `easel / 未知项目` | 完整保留原记录、ID、位置、名称和类型；显示对应条目，明确说明缺少原版编辑器 |
| `StorableWindows.json` | 继承当前 Space、选中项映射、文件夹展开、固定区折叠、侧栏宽度和显示模式 |
| 窗口原生偏好 | 使用原主窗口 frame 和 stay-on-top 设置 |
| `StorableArchiveItems.json` | 保留归档原 ID、名称、网址、来源、日期和自动/手动原因 |
| `StorableLinkRouting.json` | 读取原 URL contains 等匹配及默认 Little Arc/Space 目的地；原规则可在设置中查看 |
| `StorableKeyBindings.json` | 将可支持动作的覆盖映射到 AppKit 菜单；本机两个 unset 覆盖均生效 |
| `autoArchiveTimeThreshold(sPerProfile)` | 继承原归档间隔，支持每 Profile 设置 |
| Chromium `Preferences` 的搜索、语言、下载 | 继承搜索 URL 模板、语言请求头、默认下载目录；其余所读配置保留原值 |
| `StorableSessionRestorationData.json` 等文档 | 原始配置保留，未把 Chromium tab ID 当成 WebKit 运行时句柄 |

原 JSON 和偏好的未知字段保存在 `arcImport.rawDocuments / rawPreferences`；原偏好 plist 另有原始数据副本。未定义的字段不被伪装成已经具有对应运行行为。

## 兼容实现

Arc 的许多字典不是普通 JSON object，而是 Swift Codable 的交错数组，例如 `[key, value, key, value]`；其中 key 也可能是枚举对象。解析器同时支持 object 和这种数组。`thebrowser.company.defaultPersonalSpaceID` 之类的保留字符串不是 UUID，因此不能强制 UUID 解析后跳过；复刻版为这类 ID 生成确定性映射，同时保留原字符串。合法 UUID 保持不变。

日期使用 Apple 参考日期（2001-01-01）解释。主题原浮点值与未知字段保留在结构中；实际单色背景使用原 RGBA。文件夹展开状态取自原窗口，而非全部默认展开。原有自定义标题独立于网页动态 title。首次继承的 Today 标签从导入时开始计算复刻版的闲置时间，避免把刚继承的标签立即自动归档。

本地文件标签通过 `loadFileURL` 加载，并限定到该文档目录；远端网页不能借此跳到任意本地路径。搜索模板通过 URL 编码填入搜索词，并处理 Chromium/Google 的模板占位符。

## 数据位置与验证

实际继承的个人会话保存到 `~/Library/Application Support/ArcReplica/session.json`，文件权限为 `0600`；备份同样为 `0600`。覆盖前备份位于该目录的 `Backups/`。实际个人配置没有写入项目 `source/`、`analysis/` 或交付压缩包。

`ArcConfigTool` 的默认行为只读配置并输出脱敏核对结果。测试夹具使用合成的名称、域名和 ID；覆盖非 UUID ID、多 Profile、嵌套文件夹、混合顺序、三窗格比例、未知字段、恢复、损坏输入和来源不变性。`validate_arc_import.py` 在临时会话中装载本机原配置，禁用网页导航，完成界面检查后删除临时会话，并核对原配置哈希未变化。

## 未完成的“完全共用”能力

工作区和标签配置继承不等同于完整浏览器环境共用。Chromium 的 Cookie、已登录会话、密码、Chrome 扩展、渲染进程历史、Arc 账号和云同步尚未迁移或共用。Easel 原数据虽然保留，复刻版也没有原版画布编辑器。任意嵌套的分屏树和未映射的设置同样不能声称已完整支持。

如果“完全复用”还要求这些运行能力，以及两边对同一配置持续双向写入，就需要另外实现 Chromium 运行时兼容及原格式的并发/冲突处理；当前 0.2.0 不具备这一能力。
