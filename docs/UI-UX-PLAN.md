# Arc Replica UI/UX 深度优化方案

> 状态：实施中，进度见第 6 节。本文基于 2026-12-09 的工作树（`master@361eb88`）写成。
> **更正（2026-12-10）：本方案写作时无法查看那张窗口截图**（当前运行的模型不支持看图）。原文写成「截图里…」的现状描述不是对画面的观察，而是从代码推断的，现已改为引用代码事实；其中关于观感的判断需要对照真实界面再确认。
> 范围包括主窗口（侧栏、工具栏、页面卡片）、浮层（命令栏、查找、二维码、提示），以及资料库与设置。
> 约束（来自项目技能）：不动登录、凭据回填、Cookie 续期和 Profile 隔离逻辑；复用现有 `BrowserStore`、`BrowserCommands` 与 `InterfaceID` 入口；每一项都要能被 `RuntimeUIRunner` 等现有原生 UI 用例继续验证。

---

## 0. 总体诊断

| # | 问题 | 证据 | 影响 |
|---|---|---|---|
| D1 | **没有设计令牌**：颜色、圆角、字号都写死在视图里 | `.black/.white.opacity(` 共 45 处（`SidebarView` 一个文件就占 27 处）；圆角有 11 种取值（4/6/8/9/10/12/14/15/16/18/30）；`.system(size:)` 有 17 种字号（8 到 64） | 视觉节奏不统一，改一处要改十处 |
| D2 | **深色模式是有意关闭的**（更正） | `AppDelegate.swift:37` 把应用外观固定为浅色（`NSApp.appearance = NSAppearance(named: .aqua)`），界面颜色都按浅色的 Space 底色写死 | 系统切到深色后界面仍是浅色。这是产品取舍而不是缺陷；是否支持深色需要单独决定（见 P4） |
| D3 | **设置是一张很长的单页表单** | `SettingsView.body` 是一个 `Form`，里面依次放了 **19 个 Section**（原版 Arc、Profile、通行密钥、密码、离线数据、Spaces 与 Profile、一直保持打开、标签样式、ATC、Boost、云同步、广告拦截、清除数据、搜索、快捷键、空间主题、实时文件夹、导入、本地会话），而且被塞在资料库的分段控件第 8 格里（`LibraryView.swift:23`，sheet 尺寸固定为 860×590） | 难找、难扫读；`⌘,` 的心智模型不成立 |
| D4 | **作用范围不清楚** | 同一页里混着全局、当前 Space、当前 Profile、「编辑中的 Profile」四种作用域：`ProfileSettings` 有自己的 Profile 选择器，但「广告拦截」按 Profile 列出所有开关，「搜索」「清除数据」「站点搜索」又只作用于当前 Space 的 Profile | 用户很容易以为改了 A 实际却改了 B |
| D5 | **不支持减少动态效果，无障碍不完整** | 没有使用 `accessibilityReduceMotion`；新加的悬停动画和 Space 切换动画都没有降级。P0 已加入 `Motion` 令牌，侧栏的悬停、选中动画和设置目录的跳转已遵从该设置，其余动画尚未迁移 | 不符合 macOS 人机界面指南 |
| D6 | **中英混排不一致** | 侧栏分组标签 `PINNED`/`TODAY` 是英文大写，其余界面是中文；起始页有 `ARC REPLICA / LOCAL EDITION` | 品牌调性和本地化不统一 |

---

## 1. 设计系统（地基，优先做）

### 1.1 新建 `ArcReplicaDesign/Theme/DesignTokens.swift`

现有 `ReplicaTheme` 只放布局常量，新的令牌文件与它并列，不另起一套，在同一个模块里扩展。

```swift
/// source/Sources/ArcReplicaDesign/Theme/DesignTokens.swift（已实现）
public enum Ink { primary = 黑 0.90, secondary = 黑 0.70, tertiary = 黑 0.50, quaternary = 黑 0.40 }
public enum Surface { field = 白 0.34, hover = 白 0.32, tile = 白 0.42, tileHover = 白 0.56, selected = 白 0.78, edge = 白 0.5 }
public enum Line { hairline = 黑 0.07, separator = 黑 0.15 }
public enum Fill { subtle = 黑 0.055, divider = 黑 0.09, scrim = 黑 0.16, scrimDeep = 黑 0.25 }
public enum Radius { xs = 4, sm = 8, md = 10, lg = 12, xl = 14, xxl = 16, hero = 30 }   // 11 种取值收敛为 7 档
public enum TypeScale { caption = 10, body = 12, callout = 13, headline = 15, title = 20 }
public enum Motion { quick = .easeOut(0.12), standard = .spring(response: 0.28, dampingFraction: 0.86) }
public struct DropShadow { row, card, floating, panel }
```

- **墨色四档**（替代 45 处 `.black.opacity` / `.white.opacity`）：原来的 12 种墨色不透明度收敛为 4 档，12 种白色叠加收敛为 6 种表面色。相邻取值合并时差异不超过 0.05（例如 0.65 / 0.7 / 0.72 统一为 0.70），肉眼不可辨。
- **不随外观变化**：应用固定为浅色外观，所以令牌是固定值。将来若放开浅色锁定，只需让令牌随外观取值，并同时为 Space 底色准备深色版本；只改墨色会让浅色底上出现白字。
- **减少动态效果**：`motionAnimation(_:value:)` 和 `withMotion(_:)` 在系统开启「减少动态效果」时不做动画。
- **检查**：`tools/check_design_tokens.py` 拒绝 `Features/` 里新增内联的 `.black.opacity(` / `.white.opacity(` 和数字圆角，已并入 `make design-checks`。确属一次性的取值在该行写 `paint-raw`。
- **字号**：`TypeScale` 已定义，目前只在取值完全一致的几处做了替换（侧栏、工具栏、二维码卡片、设置目录）；其余字号尚未迁移，也没有加检查。
- **材质**：浮层统一用 `.regularMaterial`，加 `stroke.hairline` 描边和 `shadow(0.12, r: 16, y: 6)`；FindBar 现在是 `shadow(radius: 10)` 而且没有描边（`FindBar.swift:30-32`），以此为准对齐。

### 1.2 迁移策略

- 第一步只做机械替换，视觉不变：`.black.opacity(0.7)` 改成 `Ink.secondary`，确保现有截图类用例零差异。
- 第二步再调数值。每批调整只动一个组件，配合截图对比。
- `tools/` 下加一个 lint 脚本，禁止 `Features/` 里新增 `\.(black|white)\.opacity\(` 和裸 `cornerRadius: <数字>`，纳入 `make design-checks`。

---

## 2. 主窗口

### 2.1 侧栏

| 项 | 现状（代码） | 建议 |
|---|---|---|
| 顶部字标 | `arc replica` 用 13pt 圆体加字距；上方留 42pt，右侧是 ⚙︎ 菜单（`SidebarView.swift`，`padding(.top, 42)`） | 字标与红绿灯按钮对齐到同一基线，向右让出 78pt，侧栏头部比现在矮 20pt，省下的空间留给列表 |
| 搜索框 | 已做描边和 `⌘T` 键帽 | 悬停时提亮底色；放进 `SidebarHoverReader` 复用 |
| 收藏格 | 每格 58pt 高，图标 15pt，间距 10pt | 宽度不够放 3 格时自动改为 4 列小格（44pt），带悬停放大的 tooltip；拖拽排序时显示占位格 |
| 分组标签 | `PINNED 3` 是 9→10pt 英文大写 | 改成中文「固定」「今天」，用 11pt 半粗体、次级墨色；悬停时右侧才显示快捷按钮；TODAY 行已有「整理」「清空」，同样改为悬停时才显示 |
| 行缩进 | 子项每级缩进 12pt（`listRow` 的 `.padding(.leading, 12 * depth)`），图标列没有固定宽度 | 每级统一缩进 14pt；图标列固定 16pt 宽，嵌套层级加一条 1pt 的引导竖线（`stroke.hairline`），方便看清层级 |
| 行高 | `SidebarListRow.entry = 36` | 默认改为 32；在设置的「外观」里提供「紧凑 28 / 标准 32 / 宽松 36」三档（需同步 `SidebarListRow.height`，并回归 `SidebarList` 滚动位置的相关用例） |
| 选中态 | 已改为白底 0.78 加轻阴影 | 再加 120ms 的位移动画：选中底块在行之间滑动（`matchedGeometryEffect`），这是 Arc 的标志性手感；减少动态效果时直接切换 |
| 关闭按钮 | 已改为平时 0.28、悬停时 0.9 | Today 区的「×」语义是归档，悬停时图标换成 `archivebox`，tooltip 同步，避免让人以为会丢数据 |
| 滚动条 | `SidebarScrollView` 没有指定 `scrollerStyle`，滚动条样式跟随系统设置 | 强制 `scrollerStyle = .overlay`，轨道不常驻；只在滚动或悬停时显示细滚动条 |
| 底栏 | 资料库、Space 圆点、＋ | Space 圆点下方显示当前 Space 名称，1 秒后淡出（切换反馈）；＋ 改为菜单：新建标签 / 文件夹 / Space / 分屏 |
| 侧栏配色 | Space 颜色直接铺满整个窗口背景 | 增加从上到下的轻微渐变（亮度 +4%），和 Arc 原版的质感一致（深色模式取决于是否放开浅色锁定） |

### 2.2 工具栏 / 地址行

代码：地址是一个胶囊按钮（锁图标、主机名、下箭头），`复制`、`编辑` 是紧邻它的两个独立按钮（`BrowserToolbar.swift`）。

- **地址胶囊**：把 host、`复制`、`编辑` 合成一个胶囊。平时只显示锁和 host；悬停时胶囊变成可见的浅色底，`复制` 和 `编辑` 以图标按钮（`doc.on.doc`、`pencil`）的形式从右侧淡入。点击 host 直接进入编辑（等同 `⌘L`）。复制成功后胶囊内显示 1 秒「已复制 ✓」的微反馈，替代全局 banner。
  - 保留 `InterfaceID.command(.copyLink)` 和 `.editAddress` 的可访问标识，现有用例照常可以点到。
- **安全指示**：HTTP 显示 `exclamationmark.triangle` 加「不安全」字样；`file://`、`arc://` 显示对应图标。
- **页面加载进度**：在页面卡片顶部画一条 2pt 的进度线（accent 色），替代目前 reload 按钮的状态变化。
- **对齐**：工具栏左组和红绿灯按钮的间距、右组和页面卡片右边缘对齐到同一个 12pt 网格。
- **窄窗口**：宽度小于 720 时 `复制`、`编辑` 收进 ⋯ 菜单（复用现有的 `ToolbarMeasure` 测量逻辑）。

### 2.3 页面卡片与浮层

- **查找栏**：（代码）已有匹配结果文字和上一个 / 下一个 / 关闭按钮，没有区分大小写开关；阴影是 `shadow(radius: 10)`，没有描边。改为贴住卡片右上角，往里缩进 8pt；补上区分大小写开关；风格统一使用 1.1 节的浮层材质。
- **命令栏（⌘T）**：
  - 结果按「标签 / 历史 / Space / 命令 / 搜索建议」分组，分组标题与侧栏分组标签用同一套样式。
  - 选中行右侧显示动作提示：`↩ 切换`、`⌘↩ 新标签`、`⇧↩ 分屏`。
  - 输入以 `>` 开头时进入纯命令模式；命令行显示快捷键键帽（复用 `BrowserCommands.definition(_).effectiveShortcut`）。
  - 打开动画：从顶部轻微下落 8pt 并淡入（减少动态效果时只淡入）。
- **起始页**：去掉写死的颜色，改用 Space 色系；把 `ARC REPLICA / LOCAL EDITION` 换成最近关闭的 3 个标签、常用站点这类真正有用的内容；`⌘ T` 改为键帽样式。
- **Toast / message**：统一成底部居中的胶囊（现在位置写在 `WorkspaceView.swift:~95`），带图标和「撤销」按钮，并支持连续消息排队。
- **页面卡片**：已加阴影。分屏时两张卡片之间的间隔改为 6pt，焦点窗格加 1.5pt 的 accent 内描边，非焦点窗格降低 3% 亮度。

---

## 3. 设置（重点）

### 3.1 信息架构重组

> **已实现的做法（2026-12-10，与下文原方案不同）**
> 设置仍在资料库的 sheet 里，没有改成独立窗口，也没有按类别分页。原因：现有的原生 UI 检查都是在主窗口的 `attachedSheet` 里按名字查找设置控件，控件一旦不在这个 sheet 的视图层级里，这些检查就会全部失效。
> 实际做法是「目录 + 章节」：
> - 左侧新增目录 `SettingsOutline`，列出 11 个类别，每行标注作用范围（全局 / 当前 Space / 当前 Profile / 当前网站）。
> - 目录顶部有搜索框，按类别名和类别内的设置名过滤类别（`SettingsCategory.keywords`）。
> - 右侧仍是一张 `Form`，但内容按类别重排成 11 个章节，每章以标题行开头（`SettingsCategoryHeading`），写明「只影响 Profile「某某」」这样的作用范围。
> - 点击目录滚动到对应章节。所有控件都留在窗口里，原有的设置检查不需要改动；新增了一项检查，验证目录列出全部章节、点击后章节标题和首个控件进入可视区域、再点「通用」能回到开头。
>
> 还没做：独立的「Profile 选择条」（搜索和清除数据仍然只作用于当前 Space 的 Profile，现在只是在标题里写明）、按控件定位的搜索、独立设置窗口。下文保留为原方案，作为后续方向。

把设置从资料库的 sheet 中拆出来，做成独立的 `Settings` 场景（`⌘,`），使用 `NavigationSplitView`：左侧分类列表，右侧是分组 `Form`，窗口最小尺寸 720×520，并且记住窗口尺寸。资料库分段里的「设置」格改为跳转入口，保留现有 `LibraryPage.settings`，避免破坏现有调用。

| 新分类 | 内容（来源 Section） | 作用域标记 |
|---|---|---|
| **通用** | 设为默认浏览器、导入书签（导入与默认浏览器）、本地会话路径（本地会话） | 全局 |
| **外观** | Space 配色、自定义背景色（合并「Spaces 与 Profile」里的配色 Picker 和「空间主题」里的 hex 输入，两者重复）、侧栏密度、深色模式跟随系统/浅色/深色、减少动态效果提示 | 当前 Space 或全局 |
| **Spaces 与 Profile** | 当前 Space 绑定哪个 Profile、新建 Profile，以及 Profile 设置（自动归档、历史上限、Cookie 续期） | 编辑中的 Profile |
| **标签页** | 一直保持打开、按网址设置标签样式、实时文件夹 | 全局 |
| **搜索** | 默认搜索引擎、站点搜索 | 编辑中的 Profile |
| **链接分流** | Air Traffic Control | 全局 |
| **快捷键** | 快捷键 | 全局 |
| **隐私与安全** | 广告与追踪拦截、清除浏览数据 | 编辑中的 Profile |
| **密码与通行密钥** | 密码与自动填充、浏览器通行密钥访问（只改布局，逻辑不动） | 全局 |
| **Boost** | Boost 编辑器 | 当前网站 |
| **同步** | 原版 Arc（实时同步、重新继承）、离线数据、云同步 | 全局 |

**作用域统一（D4）**：「Spaces 与 Profile」「搜索」「隐私与安全」三页顶部放同一个 Profile 选择条（复用 `ProfileSettings.selectedProfileID` 的逻辑并上提为共享 `@State`），默认选中当前 Space 所属的 Profile，并在副标题中写明「正在编辑：工作 Profile · 用于 3 个 Space」。这样「搜索」和「清除数据」也能编辑非当前的 Profile（底层 API 本来就接收 `profileID`，比如 `clearBrowsingData(profileID:)`）。

**设置搜索**：目录顶部的搜索框已实现，按类别名和类别内的设置名过滤类别。原方案的「按控件建立索引并定位到具体控件」尚未做。

### 3.2 各页细节

**通用 / 外观**
- Space 配色 Picker 改成一排 24pt 的色块按钮，末尾一个「＋自定义」打开 `ColorPicker`，取色结果写回 hex；替代目前的文本框加「应用背景色」按钮。用户不需要知道 hex。
- 实时预览：右侧放一个缩略侧栏预览，跟着颜色和密度即时变化。

**快捷键**（目前最难用）
- 现状：一个命令 Picker、一个按键文本框、四个修饰键 Toggle，再加保存按钮，一次只能看到一个命令（`FeatureGapSettings.swift:156-187`）。
- 方案：改成 `Table`，列为「命令 | 分类 | 快捷键 | 重置」，可按 `command.section` 分组和搜索。点击快捷键单元格进入录制状态（显示「请按下快捷键…」），通过 `NSEvent.addLocalMonitorForEvents` 捕获一次 keyDown 后写入 `store.setShortcut`；Esc 取消，⌫ 清空（等价于现在的「留空保存」）。
- **冲突检测**：录到的组合和其他命令或系统保留组合冲突时，单元格变成 warning 色，并提示「与"重新载入"冲突，替换？」。
- 「全部恢复默认」按钮，点击前要求确认。

**搜索**
- 站点搜索从「三个文本框加添加按钮」改成 `Table`（关键词 | 名称 | 模板），支持行内编辑、＋/− 按钮和模板实时校验（缺 `{searchTerms}` 时字段描红，替代现在提交后才弹的 `store.message`）。
- 提供「从当前网站创建」：在当前页搜索后一键生成模板。

**链接分流（ATC）**
- 现状：域名输入框、Little Arc 开关和一个文案会变的按钮挤在同一行，目标 Space 隐式等于当前 Space（`SettingsView.swift:278-294`）。
- 方案：用 `Table` 显示规则（域名 → 目标），目标列是 Picker，选项为各 Space 加上 Little Arc，显式选择，不再依赖当前 Space。原 Arc 导入的规则用灰色「来自原 Arc」标签显示并设为只读，可以一键「复制为本地规则」。
- 增加「测试一个网址」输入框，实时显示会被送到哪里（调用 `RoutingRule` 的现有匹配逻辑）。

**标签页**
- 「一直保持打开」「标签样式」「实时文件夹」三个列表统一成同一个列表组件 `SettingsRuleList`（空状态、＋/−、行内校验、拖拽排序），消除三套不一样的「添加/删除」写法。
- 实时文件夹的 Picker 在当前 Space 没有文件夹时为空，应改为显示空状态「当前 Space 还没有文件夹」并提供「新建文件夹」。

**隐私与安全**
- 清除浏览数据：增加时间范围 Picker（最近 1 小时 / 今天 / 7 天 / 全部）。底层 `clearBrowsingData(... since:)` 已支持 `since`，现在 UI 写死了 `.distantPast`。
- 确认对话框保留现有 `NSAlert` 文案逻辑（与「资料库设置里的删除确认」用例对齐），只把「清除」按钮设为 `hasDestructiveAction`。
- 广告拦截显示每个 Profile 的规则编译状态和最近拦截计数（如有）。

**Boost**
- 编辑器从 120pt 和 80pt 高的 `TextEditor` 改成可拖拽高度的等宽编辑区，有行号；「保存」后在当前页即时预览，加一个「在此网站暂停 Boost」开关；左侧列出所有已有 Boost 的域名（现在只能编辑当前网站，看不到其他网站的）。

**同步**
- 「原版 Arc」「离线数据」「云同步」三块状态信息很多（`SettingsView.swift:137-186, 328-354, 364-425`），改为**状态卡片**：顶部一行状态（✓ 已同步 · 3 分钟前 / ⚠ 2 项冲突 / ⏸ 已关闭），下面是主要操作按钮，详情收进 `DisclosureGroup`。
- 冲突处理按钮区分主次：「保留复刻版」为主按钮，「采用原 Arc」为次按钮并附带说明「处理前会备份」。
- 离线补齐的计数从一句「已补齐：历史 N、密码 N…」改为 6 个小格的网格，每格写类别名和数量，失败项标 warning 色。
- **不改变**用户已选定的「独立保存」模式和同步逻辑，只改呈现方式。

**密码与通行密钥**
- 只调整布局：状态文本加上状态图标（✓ 已授权 / ✗ 被拒绝 / ? 未申请），按钮按主次排列。**不改动 `BrowserPasskeyAccess` 或任何凭据逻辑。**

### 3.3 通用表单规范

- 说明文字统一放在 Section 的 `footer:` 里，不再在 Section 第一行放 `.caption` Text（目前有 15 处以上）。
- 危险操作统一使用红色 role 和确认框；可撤销操作统一给 Toast 加「撤销」。
- 输入校验做到实时：不合法时字段描红并在下方给一行提示，提交按钮置灰；不再提交后才弹 message。
- 所有新控件都分配 `accessibilityIdentifier`，并在 `InterfaceID` 中集中定义。

---

## 4. 资料库

- 现状：一条 460pt 宽的 8 段分段控件，下面一个通用「搜索」框，整体是 860×590 的固定 sheet（`LibraryView.swift:15-31`，`WorkspaceView.swift:113`）。
- 方案：
  - 移出「设置」后剩 7 段，改用左侧图标列表导航（类似 Arc 的 Library），窗口可以调整大小，并记住尺寸。
  - 每页都有空状态插图和一句引导语，例如「还没有下载」「历史会在这里出现」。
  - 历史页按「今天 / 昨天 / 本周 / 更早」分组，支持按网站聚合和批量删除（需确认）。
  - 下载页：进度条、暂停/继续、「在 Finder 中显示」，失败项可重试（复用 `DownloadCoordinator`）。
  - 搜索框使用 `.searchable` 并支持 `⌘F` 聚焦。

---

## 5. 无障碍与国际化

- 所有动画都经过 `Motion` 令牌，统一遵从减少动态效果。
- 开启「增强对比度」时，`stroke.hairline` 的不透明度翻倍，选中底块的不透明度提到 0.92。
- 侧栏行的 VoiceOver 标签按「标题，已选中，已静音，已标记」的顺序组合（已有 `tabAccessibilityValue`，补上选中状态）。
- 分组标签、起始页等残留的英文 UI 字符串统一改成中文；`Space`、`Profile`、`Boost`、`Little Arc` 作为产品术语保留英文。
- ✅ 已修复（2026-12-10）：工具栏的后退、前进、重新载入和页面菜单是纯图片的 AppKit 按钮。这类按钮在无障碍树里暴露的是它的 cell 而不是视图，所以原来设在视图上的名字和标识读屏和检查都看不到，读出来是符号的英文名（`Back`、`Forward`、`refresh`、`More`）。现在名字和标识同时设在 cell 上（`BrowserToolbar.swift`）。

---

## 6. 实施路线

| 阶段 | 内容 | 预估改动 | 验收 |
|---|---|---|---|
| **P0 地基** ✅ 已完成 | `DesignTokens` 和语义色；机械替换 45 处 opacity 和 11 种圆角；加 lint | Design 模块 +1 文件；Features 约 15 个文件 | `make design-checks` 通过；对重新构建后的应用实测 `window-ui-checks` 142 通过 / 4 失败（4 项是改动前就失败的「蓝色像素」检查），`workspace-ui-checks` 全部通过。见第 8 节关于先构建再检查的说明 |
| **P1 设置重构** ◐ 第一步已完成 | 独立 Settings 场景、11 个分类、Profile 作用域条、设置搜索、`SettingsRuleList`（已完成的是目录、章节重排、类别搜索，见 3.1 的说明） | Settings 目录拆成约 12 个文件；`LibraryView` 加跳转 | 现有设置相关用例（一直保持打开、删除确认、同步开关）的 identifier 不变且全部通过；新增 Profile 作用域切换用例 |
| **P2 高频交互** | 快捷键录制表、ATC 表、搜索表、清除数据时间范围、配色色块 | 3 到 4 个组件 | 新增：录制快捷键后真实按键触发；冲突提示；ATC「测试网址」结果与 `RoutingRule` 实际路由一致 |
| **P3 主窗口打磨** ◐ 部分已完成 | 地址胶囊、滚动条 overlay、行缩进与引导线、密度三档、选中滑动、命令栏分组、查找计数、Toast（已完成：行缩进与引导线、选中滑动、设置改动后的撤销提示，见 8.4） | Sidebar、Toolbar、CommandPalette、FindBar | `workspace-ui-checks` 和 `window-ui-checks`；行高变化后回归「侧栏滚动条默认在底部」 |
| **P4 深色模式**（前提是决定放开 `AppDelegate` 里的浅色锁定） | 语义色的深色取值、Space 色转暗、起始页、浮层 | 只改令牌文件和少量视图 | 在 `NSApp.appearance = .darkAqua` 下跑截图用例，人工检查侧栏、命令栏、设置三处 |
| **P5 资料库** | 侧边导航、空状态、历史分组、下载操作 | Library 目录 | 下载与历史用例 |

每个阶段单独提交，先跑一遍基线再跑改动后的检查。**先构建再检查**：`make window-ui-checks` 和 `make workspace-ui-checks` 只运行 `source/.build` 里已有的应用，不会重新构建。改完代码要先执行 `python3 source/scripts/build_app.py --debug`，否则跑的是旧程序（见第 8 节）。

剩余的已知失败：`window-ui-checks` 有 4 项「蓝色像素」检查（`Preview selection exports the blue source pixels…` 和 `Annotation hits the selected blue patch…`）失败。它们在改动之前的程序上同样失败，与界面改动无关，原因尚未排查。`workspace-ui-checks` 原先在 `command.back` 处中断，已修复，见第 8 节。

---

## 7. 明确不做 / 不动

- 不修改登录、凭据回填、Cookie 续期、Profile 隔离、通行密钥签名相关逻辑，只调整它们在设置里的布局。
- 不改变「完整继承 Arc 后独立保存」的配置模式。
- 不引入第三方 UI 库；只用 SwiftUI、AppKit。
- 不改 `InterfaceID` 中已有的标识符，自动化用例依赖它们。

---

## 8. 实施记录（2026-12-10）

### 8.1 已完成

| 内容 | 位置 |
|---|---|
| 设计令牌：墨色 4 档、表面色 6 种、分隔线、填充、圆角 7 档、字号、动效、阴影 | `ArcReplicaDesign/Theme/DesignTokens.swift` |
| `Features/` 里 45 处内联的半透明黑/白和 11 种圆角全部换成令牌；新增 `motionAnimation` / `withMotion`，遵从「减少动态效果」 | `Features/` 下 16 个文件 |
| 检查脚本，并入 `make design-checks` | `tools/check_design_tokens.py`、`Makefile` |
| 设置目录、章节重排、类别搜索、章节标题写明作用范围 | `SettingsCategory.swift`、`SettingsOutline.swift`、`SettingsView.swift`、`FeatureGapSettings.swift` |
| 设置目录的 5 项检查（列出全部章节、标题写明作用范围、点击后标题进入可视区域、首个控件一起进入、点「通用」回到开头） | `RuntimeUIRunner.checkSettingsOutline` |
| 导航按钮和页面菜单按钮的无障碍名字与标识 | `BrowserToolbar.swift` |

### 8.2 过程中发现并修正的问题

- **页面卡片阴影压暗了页面右侧的留白**。原先加的阴影半径是 6pt，延伸到了卡片右侧 5pt 处的取样点，让两项 Space 配色检查失败（`windowBackground` 要求那里的像素等于 Space 的纯色）。这个检查守护的是一条合理的设计约束，所以改的是界面：阴影收紧到半径 2.5pt（`DropShadow.card`）。
- **`workspace-ui-checks` 自 `bb59b9d`（12 月 9 日，为前进、后退和重新载入加入长按菜单）起无法通过**，停在 `command.back`：那次改动引入的自定义导航按钮没有把名字和标识暴露给无障碍树，按名字查找按钮的检查找不到它。修复分两处：
  - 名字和标识设在 cell 上（见第 5 节）。
  - 无障碍「按下」改为在下一轮事件循环派发命令。同步执行时，紧跟在上一条导航之后按下的后退或前进会被 WebKit 拒绝；这里原先的 SwiftUI 按钮就是延迟派发的。这一点是用运行结果验证的：同步时「后退」失败，改为下一轮派发后，后退和前进以及整个工作区检查全部通过。
- **更正此前的验证结论**。12 月 10 日较早的几轮里，我报告「UI 检查在改动前后结果一致、没有新增失败」，那些结论不成立：`make window-ui-checks` / `make workspace-ui-checks` 不构建应用，当时跑的是改动之前的旧程序，可执行文件的哈希从头到尾没有变过。本节的数字都来自先执行 `python3 source/scripts/build_app.py --debug` 再运行的检查。

### 8.3 尚未做

P1 的其余部分（Profile 选择条、按控件定位的搜索、独立设置窗口）、P2、P5 全部未开始；P3 做了一部分，见 8.4；P4 取决于是否放开浅色锁定。3.1 节的原方案仍然有效，作为后续方向。

### 8.4 侧栏与设置的第二轮（2026-12-10）

范围是侧栏的日常操作和设置改完之后的反馈。数据模型只多了三个可选的开关字段，没有这些字段的旧会话解码后行为不变。

**已完成**

| 内容 | 位置 |
|---|---|
| 文件夹右键菜单：重命名（双击也行）、新建子文件夹、展开全部和折叠全部（⌥ 点击同样生效）、在文件夹里新建标签页、在分屏中打开全部标签页、删除前写明会移走什么的确认框 | `SidebarView.folderMenu`、`BrowserState.openSplit` 等 |
| 拖放反馈：停在折叠的文件夹上会自动展开，被拖的行变淡，插入线左端有一个圆点 | `SidebarView.folderTargeted`、`trackDrag` |
| 侧栏键盘走行：↑↓←→、回车、空格、⌫、Esc，焦点是一圈强调色描边；回车打开后键盘留在侧栏 | `BrowserStore+SidebarKeys.swift`、`SidebarFocus.swift` |
| 「已标记 N」开关；折叠的文件夹显示子页面的图标；已关闭的固定标签变淡；开着「增强对比度」时暖色底和层级导轨加深 | `SidebarView.taggedChip`、`folderSummary`、`SidebarListRow.rows(in:)` |
| 选中底是列表共用的一块，在行之间滑动 | `SidebarSelectionBlock`、`SidebarScrollView.placeSelection` |
| 文件夹开合用表格的行插入和移除动画；「减少动态效果」下退回整表重载 | `SidebarScrollView.replaceRows`、`SidebarListRow.change(from:to:)` |
| 设置里新增「标记与文件夹」一节：标记的页面启动时自动载入、打了标记的标签悬浮时自动切换、新建的文件夹默认折叠、新建文件夹的默认图标 | `FeatureGapSettings.tagsAndFolders` |
| 改了 Space 配色、快捷键或分流规则后，设置底部出现带「撤销」的提示，8 秒后自动消失 | `BrowserStore+SettingsUndo.swift`、`SettingsUndoBar` |
| 作用范围：章节标题悬停时说明范围，Profile 类章节列出它用于哪些 Space；实时文件夹的规则旁标出「当前 Space」 | `SettingsCategoryHeading.hint`、`SettingsScopeChip` |

**验收**（构建 `23cd3374…`，各套件用的是同一个构建）

- 领域检查 475 项全部通过，其中新增的覆盖文件夹命令、分屏组和三个开关的保存与还原。
- 设计令牌检查通过，没有内联值。
- 窗口套件从 146 项增加到 189 项，185 项通过；失败的仍是那 4 项「蓝色像素」检查，连续两轮结果一致。
- 工作区套件：浏览 40 项、重开 12 项，全部通过。

**过程中发现并修正的问题**

- **整棵树折叠的极性写反了**，是领域检查抓到的：树没有全开时又关了一次。
- **走了动画之后没有给可见的行换内容**。整表重载时单元格会自己拿到新内容，行插入和移除动画不会，折叠后的文件夹行停留在展开时的样子。
- **选中底放错了两行**。取的是单元格相对它所在行视图的坐标，要先换算到表格坐标。
- **动画的范围一开始太大**。最初凡是「一段行被插入或移除」都走动画，关闭标签、移除固定项这些路径也跟着变，几项原有检查开始时灵时不灵。现在只有文件夹开合才动画。
- **在更新里提前强制布局，会让合成点击落进还在重排的行**。去掉之后那三项关闭固定标签的检查才稳定下来。
- **这台 Mac 开着系统「键盘导航」**，SwiftUI 给每个按钮盖一层内部视图后，辅助功能的命中测试停在整行的容器上。在未改动的提交上复现过，是原有现象；检查工具加了一层兜底，并改为先等行可点击再操作。

**没有自动检查、需要人工确认的**

拖放的三处视觉反馈（检查工具做不了真实的鼠标拖动）；开着「增强对比度」时的加深；已关闭固定标签的变淡。

**尚未做，或需要先定**

- 多色 Tag、文件夹颜色：要改数据模型和 Arc 导入的衔接，等确认做不做。
- 留白令牌：要先定刻度。侧栏的字面量内边距有 16 种取值，其中几处直接决定行高，归档会改变行的尺寸。
- 侧栏密度三档、设置里按控件定位的搜索、Profile 选择条。
