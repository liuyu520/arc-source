# Arc 原生交互复刻与逆向分析

**0.6.2 让原 Arc 彻底可离线消失：除了在配置之外接管历史、登录项、Cookie、图标、扩展和 Boost，`arc://` 内部页面改为本地渲染，原 ArcCore 框架也留私有副本并按需打进应用包。** 扩展沿用原 Hide 状态；未知 `arc://` 地址也留在本地页面；归档被信息守卫拒绝时会在设置页保留“待重试”提示。 后台配置读取继续在串行队列并保护迟到结果；已有后台保存、分屏保护、统一命令、下载续传、历史检索和私有图标缓存复用同一批入口。开发入口见 [二次开发指南](docs/DEVELOPMENT.md)、[图标资源](docs/ASSETS.md) 与 [依赖说明](docs/DEPENDENCIES.md)。

**工作区默认在首次继承后独立保存。** 在「设置 → 原版 Arc → 与原版 Arc 实时同步」可以随时切换。关闭后立即停止从原版 Arc 自动合并，重启会记住选择。开启后每 5 分钟自动检查，也可点「立即检查」。原版切换 Space 或标签页时，复刻版保留当前浏览位置。处理标签改名冲突时，已打开的网页和表单草稿也会保留。手动重新继承会先备份当前会话，并保留所选模式。旧版自动开启的会话会先备份再迁移。[配置模式与可选联动](analysis/ARC-FOLLOW.md)

**新增「设置 → 资源缓存」：按网址前缀缓存静态资源。** 地址以规则前缀开头（例如 `https://chatgpt.com/cdn/assets/`）的资源由应用保存一份，有效期内再次请求时直接读取，不重新下载；所有 Profile、Space 和隐私窗口共用，同时命中多条规则时使用最长的前缀，改规则对已打开的页面立即生效。这一层接管的是页面用 `fetch` 发起的同源 GET 请求；由 `<script>`、`<link>`、`<img>` 等标签发起的请求仍走 WebKit 自身的磁盘缓存，响应头允许时（如上例的 `max-age=31536000`）WebKit 在重新打开和刷新时本来就不会重新下载。验证命令 `make static-cache-checks`。

来源顺序为 `ARC_REPLICA_ARC_SOURCE` → 实时 Arc 目录 → 私有离线归档，原数据始终只读。原生 ArcCore 已通过隔离网页、测试 Cookie 和目录落点验证；普通启动使用 WebKit；ArcCore 已接入同一工作区的临时本地验证模式，框架按 `ARC_CORE_FRAMEWORK` → 私有副本 → 应用包内 → 原 Arc 包查找，删掉原包后原生检查仍全部通过；没有 Arc 的新机器把 `ARC_REPLICA_FRAMEWORK` 指向打包附带的框架副本即可构建，独立 Chromium 副本的原生验证单列在 [运行时说明](analysis/NATIVE-RUNTIME.md)。

目标样本是本机 `/Applications/Arc.app` **1.168.0 / 88413**。这里提供可编辑、可编译、可运行的独立 macOS 浏览器项目，以及针对原样本的类型元数据、指令、函数反编译和架构分析。

复刻程序名为 **Arc Replica**，使用 Swift、AppKit、SwiftUI 和 WebKit；这是核心交互的独立实现，**不是恢复出的 Arc 完整源码，也不包含 ArcCore/Chromium 引擎**。原版的云端同步、Arc Max 和 Easels 等功能未实现；本地 Chrome 格式扩展由 WebKit 运行。

**0.2.0 已接入本机原 Arc 的工作区配置。** 普通启动时会将旧复刻版会话备份，然后自动继承现有 Arc 的 Spaces、标签、Favorites、嵌套文件夹、分屏组、顺序、原始 ID、主题、窗口焦点、侧栏宽度和归档。当前本机配置为 **3 个 Spaces、136 个网页标签、10 个文件夹、1 个分屏组、4 个 Easel 项目、9 个归档标签**；全部 **158 个侧栏节点** 均有对应记录。Easel 原始数据和位置会保留，但仍不提供原版编辑器。

配置默认从 `~/Library/Application Support/Arc` 和原 Arc preferences 读取，复刻版之后独立保存；可以在设置中“重新继承原 Arc 配置”。导入会核对完整结构，未通过时停止导入。原始个人 URL、标题和配置只保存在用户的 Application Support 目录中，不进入源码/应用压缩包。结构与界面验收见 [Arc 配置核对](analysis/arc-import-validation.json)、[原生界面核对](analysis/arc-import-ui-checks.json)；完整兼容范围见 [配置复用说明](analysis/ARC-CONFIGURATION.md)。

## 直接启动

本机已构建应用：

```sh
open 'source/.build/Arc Replica.app'
```

也可解压 [应用压缩包](artifacts/ArcReplica-macos-arm64.zip) 后双击 `Arc Replica.app`。构建目标是 Apple Silicon / macOS 14+；本轮实际运行环境是 macOS 26.6.2。应用为本地 ad-hoc 签名，未做 Apple 公证。

## 已实现

| 功能 | 当前行为 |
| --- | --- |
| 侧边栏与 Spaces | 独立标签列表、配色、重命名、创建/删除、拖动改变侧栏宽度、隐藏侧栏 |
| Favorites / Pinned / Today | 同 Profile 的 Favorites 跨 Space 可见；固定标签保留原始网址；Today 可归档 |
| 侧栏 Tag | 右键标签选择「添加 Tag」，该行或收藏卡片立即高亮。可同时标记多个标签，重启后仍保留。再次右键选择「移除 Tag」即可取消 |
| 按网址设置标签样式 | 在「设置 → 按网址设置标签样式」为网址前缀选择背景色、图标前缀或两者。所有 Space 的侧栏标签、收藏格和分屏标题都按当前网址即时更新。多条规则匹配时使用最长前缀，例如 `https://example.com/work/` 优先于 `https://example.com/`。 |
| 标签和文件夹 | 重命名、拖动排序、嵌套文件夹、原始混合排列、移到文件夹/Space、跨 Profile 移动时换用相应网站存储 |
| 更改图标 | 右键固定标签、Favorites、文件夹或 Space，选择“更改图标…”。可选系统符号、16 色纯色方块（可切成圆形），也能在输入框填 `#FF6B6B` 或点颜色井自定颜色；还可点“选择图片…”预览本地图片后点“应用”。图片随会话保存，移动或删除原图后仍可显示，也可随时恢复默认图标 |
| Command Bar | 网址/搜索、切换标签与 Space、固定、收藏、分屏、归档等命令；方向键与回车选择 |
| 地址栏 | 域名显示主机名，带端口的 IP 显示为 `192.0.2.10:8080` 或 `[2001:db8::1]:8443`。右侧的「复制」可复制完整网址。「编辑」打开多行文本框，长网址自动折行，也可以按回车分段。点「前往」或按 `⌘↩` 会拼接各行，在当前标签页打开。按 `Esc` 取消 |
| 真实浏览 | HTTP/HTTPS、本地文件标签、页面标题、前进后退、刷新、加载错误、页面内查找、缩放、打印 |
| Split View | 继承原 Arc 分屏组的多个网页、方向、比例和焦点；原有二窗格操作也保留 |
| Peek | Shift 点击链接，或从固定/收藏页点击跨域链接，显示浮层；可提升为正式标签 |
| Little Arc | `⌥⌘N` 打开小窗，`⌥⌘` 点击网页链接在同一小窗中新增横向标签。`⌘O` 将当前标签移入来源 Space，右侧菜单可选择其他 Space。详见 [Little Arc 设置](#little-arc-设置) |
| Profiles | `WKWebsiteDataStore(identifier:)` 隔离 Cookie 和网站数据；历史按 Profile 记录 |
| 按 Space 隔离 Cookie | 在「设置 → Spaces 与 Profile → Profile 设置」选择 Profile，展开「按 Space 隔离 Cookie」。可添加当前网站、编辑地址、选取子域或移除规则。按协议和完整主机名匹配，省略协议默认 HTTPS，忽略端口和路径。受影响的页面会重新加载，已有 Cookie 保留。 |
| 登录 Cookie 续期 | 普通 WebKit Profile 对 `github.com`、`google.com` 及其子域生效。会话 Cookie 从现在起保留 3 个自然月；剩余不足 6 个自然月的，在原到期日上加 3 个月；其余不改。同一期限不会因重开而反复累加。主动退出和服务端撤销仍然有效 |
| 归档与恢复 | 在“设置 → Profile 设置”选择 Profile 和“标签页自动归档时间”。初始为 12 小时，可选 24 小时、7 天、30 天等，也可跟随默认 Profile。闲置 Today 标签自动归档，资料库或 `⌘⇧T` 可恢复 |
| Boost | 当前域名的 CSS 编辑、启停、即时应用；通过独立 JS content world 写入样式文本 |
| 标签静音与播放指示 | 侧栏按真实媒体状态显示扬声器图标（`_isPlayingAudio` KVO），右键或命令面板可静音；静音写入 `BrowserTab.muted` 并随会话保存，同时作用于页面媒体元素和 WebKit 页面级静音 |
| 右上角「…」页面菜单 | 可直接复制链接、显示网址二维码、在页内查找，以及静音、固定或收藏当前标签。「页面工具」提供刷新、缩放、截图和打印。起始页也能新建标签、恢复最近归档、打开历史、下载与设置。 |
| 工具 | 在「… → 工具」输入或粘贴文本，即可生成二维码、进行 URL 编解码或 HTML 转义与反转义。切换工具会保留原文，可复制图片或文本，点「用作输入」可继续转换。URL 按参数值编码，空格转为 `%20`，解码保留字面 `+`。HTML 每次只解开一层带分号的实体。所有转换都在本机完成，起始页和命令面板也能打开。 |
| 网站自动化 | 在「… → 网站自动化」按顺序添加「填写输入框」「点击按钮」「等待元素出现」或[「执行 cURL」](#在网站自动化中执行-curl)，用上下箭头调整顺序。例如，钉钉字典页已有填写 `key` 的步骤，再添加「点击按钮」并从页面选择「搜索」即可。可选「仅保存」或「保存并运行」。勾选「再次打开此页时自动运行」后，同一 Profile 重访该完整网址时会执行流程。旧规则会作为一个填写步骤打开。 |
| 复制为 Markdown | 页面菜单、侧栏右键和命令面板提供「复制为 Markdown 链接」，输出 `[标题](网址)`。标题里的方括号与反斜杠、网址里的括号和空格会转义，无法表达成单个链接时该命令不可用。 |
| 外部链接分流 | URL 打开事件按域名后缀分流到 Space，优先最长匹配，并检查域名边界 |
| 下载 | 网页生成的文件（`blob:`、`data:`）和服务器附件共用保存面板。关闭来源标签后可继续下载，支持暂停、续传和按 Profile 查看记录，HTTP GET 文件可重试 |
| 会话存储 | 后台串行合并写入、退出等待提交、原子备份与损坏恢复、未知新版本拒绝覆盖 |

常用快捷键：`⌘T` 新标签/命令，`⌘L` 地址，`⌘W` 关闭/归档，`⌘⇧T` 恢复，`⌘S` 侧栏，`⌘R` 刷新，`⌘F` 查找，`⌥⌘I` 打开或关闭当前网页的检查器，`⌘1…9` Space，`⌃Tab` 下一标签，`⌘Y` 资料库。

复刻版的差异：继承的分屏组可以整体保留，但任意嵌套的分屏树尚未实现；Peek 采用上述简化触发规则；历史不恢复 Chromium 进程内的前进后退栈；Boost 仅支持 CSS；下载记录与服务端允许的续传信息私有保存。**WebKit 不直接共用 Chromium 的 Cookie、登录会话、密码、已安装扩展或 Arc 云服务**；本地扩展须重新安装。复杂网站的 OAuth 弹窗、DRM、摄像头/麦克风、完整下载流程和打印没有逐站验收。

## Little Arc 设置

第一个网页使用紧凑工具栏，打开第二个网页后，在地址栏下方显示横向标签栏。外部链接、命令栏、`⌥⌘` 点击和小窗内的 `⌘` 点击都会复用同一窗口。切换时保留每页的浏览记录和表单内容。标签较多时可横向滚动，或点右侧下拉按钮选择页面。

- `⌘T` 或「+」在小窗中新建标签，`⌘W` 或标签上的「×」只关闭该页。关闭最后一页时收起小窗，`⇧⌘W` 关闭整个窗口。
- `⌃Tab` 和 `⌃⇧Tab` 向后、向前切换。小窗中的 `⌘1` 至 `⌘8` 选择对应标签，`⌘9` 选择最后一个。
- `⌘O` 或右上角菜单只移动当前标签。每个标签保留自己的来源 Space 和 Profile，私密窗口保持独立。

在「设置 → 链接分流 → Little Arc」可分别设置全局快捷键、按住 `⌥⌘` 点击链接、来自其他应用的链接和闲置归档时间。首次使用时沿用导入的 Arc 偏好。全新会话默认启用前两项，外部链接默认进入主窗口。全局快捷键需要 Arc Replica 正在运行，若组合键已被占用，可在「快捷键」更改。关闭全局开关后，应用内命令仍可用。

在 macOS「系统设置 → 桌面与程序坞 → 默认网页浏览器」中选择 Arc Replica，即可用它打开其他应用发来的 HTTP(S) 链接。安装时不会更改现有默认浏览器。通过 Finder 交给 Arc Replica 的本地 HTML 和 XHTML 文件在主窗口打开。

外部链接先匹配本地最长域名后缀，再匹配导入的具体规则，最后使用默认去向。小窗沿用来源 Profile 和网站的 Space 隔离设置。移入其他 Space 时只转交网址，按目标 Space 的登录状态打开，并优先复用已有标签。

手动关闭和闲置满 6 小时的标签可在「资料库 → 归档 → 仅 Little Arc」找到。自动归档时间可修改或设为「永不」。各标签独立计时，正在使用、播放音视频或加载中的标签会跳过本轮检查。空白标签、私密窗口和已移入 Space 的页面不会重复归档。

构建后可运行 `python3 tools/validate_runtime.py --little-arc`，以临时会话和本地页面无头检查链接分流、窗口与归档。

## 管理与运行网站自动化

在「… → 网站自动化」打开当前页面的工作流。「检查」会验证当前控件、变量引用和请求格式，不会实际执行操作。「规则设置」中可以命名、设置网址匹配范围，或绑定 ⌃⌥⌘1 到 ⌃⌥⌘9。在 ⌘T 命令栏输入 `>` 和名称，选择规则即可复用或打开当前 Profile 的目标页。运行时仍会核对目标地址和文档。包含剪贴板或临时输入的规则会先打开编辑器，由你确认运行。

- 「记录」显示本次浏览器会话中最近 100 次运行里的相关结果、触发方式、步骤耗时、HTTP 状态和停止原因。不会记录填写内容或响应正文。
- 「设置 → 网站自动化」按当前 Profile 管理规则。网页离线时也可以搜索、新建、复制、修改地址、暂停、删除、导入和导出。导入和复制默认暂停且不分配快捷键。每个 Profile 在本机会话里保留最近 40 个修改或删除前的版本，恢复前请检查自动重访设置。导出的 JSON 包含实际网址与步骤内容，请妥善保管。
- 默认只匹配完整网址。可按名称忽略动态参数，或限制在同一页面路径、单页应用路由、路径前缀。源站协议、主机和端口不能跨越，租户和认证参数不能加入忽略列表。精确规则优先，多个宽泛规则同时命中时停止执行。
- 「录制」限当前文档，支持可识别的文本字段、按钮和链接。连续输入合并为一步，动态出现且有唯一 ID 的按钮会先插入等待步骤。请勿录入私密内容。切换标签或跳转会取消，停止后先检查草稿再保存。录制中的实际点击会立即触发网站行为。
- 「插入变量」只解析明确启用了变量的填写步骤。支持 `{{date}}`、`{{yesterday}}`、`{{timestamp}}`、`{{url.param.name}}`、`{{input}}`、`{{clipboard}}` 和 `{{step1.response.data.id}}`。响应按原步骤编号引用，数组下标从 0 开始，例如 `{{step1.response.0.id}}`。仅接受未截断的 JSON 标量路径。变量不替换 cURL 命令或 CSS 选择器，旧规则的双花括号仍按原文填写。
- 暂缺控件会监听页面变化并限时重试。填写后复查，若网页重绘清空了内容，最多再填一次。不会重试已提交的点击或网络请求。

## 暂停或启用网站自动化步骤

在「… → 网站自动化」中，点步骤标题右侧的开关，再选「仅保存」或「保存并运行」。暂停会保留内容和位置，手动运行和自动重访都跳过该步。例如，只想发第 3 步的 cURL 时，可以暂停前面的填写和点击。重新打开开关即可恢复，无需重建步骤。

全部暂停时仍可「仅保存」，「保存并运行」会变灰。重访设置会保留，直到有步骤启用才会再次执行。新步骤和升级前的步骤默认启用。

## 在网站自动化中执行 cURL

打开已登录的网站，点右上角「… → 网站自动化 → 执行 cURL」。从开发者工具的网络面板复制 **cURL (bash)** 并粘贴，也可以直接用本站路径发起查询。

```sh
curl '/api/items' -G --data-urlencode 'q=待处理'
```

编辑器会显示请求方法和完整目标地址。「仅保存」不发请求。「保存并运行」按顺序执行，结束后弹出「cURL 执行结果」，显示 HTTP 状态和响应正文。多个请求可按步骤切换，默认选中最后收到的响应，包括 HTTP 错误。关闭弹框后，点步骤里的「查看响应」即可重新打开，无需再次发送请求。

弹框默认格式化完整的 JSON 对象和数组，可切回「原文」或复制当前预览。每个请求最多预览前 8 KB 文本，超出时标注截断并保留原文。响应不写进规则。首次加入 cURL 时，重访自动运行会取消勾选，需要时可重新开启。自动重访不弹框，提交类请求请留意重复执行的影响。

- 仅允许与当前页面同协议、主机和端口的 HTTP(S) 请求。每次执行都由当前标签页的 WebKit 选择适用的 Cookie，包括 HttpOnly，服务器更新的 Cookie 会用于后续步骤。保存前会移除命令中的 `-b`、`--cookie`、`Cookie:` 和浏览器管理的请求头。请勿在网址、其他请求头或正文中写入密钥，这些内容会随 Profile 的规则保存。
- 支持 `-X`、`-H`、`-d`、`--data-raw`、`--data-binary` 文本、`--json`、`--data-urlencode`、`-G`、`-I`、`--url`、`--compressed` 和 `-L`（仅跟随同源重定向）等常用参数。不会调用系统 Shell，不支持文件读写、管道、命令替换或手填 Authorization。
- 仅 HTTP 2xx 继续下一步。请求超过 30 秒或失败时停止，不自动重试。点击「停止」会取消等待和后续步骤，已经到达服务器的操作可能仍会生效。

无头验收使用打包后的应用、临时会话和本地 HTTP 夹具。构建后运行 `python3 tools/validate_runtime.py --website-automation`。

## 安装本地浏览器扩展

在 **macOS 15.4 或更新版本**使用 WebKit 模式。切换到要安装的 Profile，打开工具栏的拼图图标 **扩展 → 安装本地扩展…**，选择根目录有 `manifest.json` 的文件夹、`manifest.json` 本身，或 `.zip` / `.crx` 包。核对 API 权限和网站访问范围后确认。应用保存自己的副本，不修改原文件；在同一菜单运行扩展，或进入 **管理扩展…** 启用、停用、移除。扩展只安装到所选 Profile；已有独立 Cookie 存储的 Space 也使用独立的扩展运行时和本地存储。

菜单每一行右侧是图钉。固定后，图标出现在地址栏右侧、拼图按钮的左边，点击即运行；再点图钉，或右键「取消固定」，就收回菜单。左右方向还能调整这些按钮的顺序。扩展徽章画在对应的菜单行或已固定按钮上，拼图按钮本身不加红点。扩展自带的菜单项、命令和选项页从该图标的右键打开。固定状态按 Profile 写在扩展清单里，旧清单没有这个字段时视为未固定；停用时按钮先离开地址栏，再次启用后回到原位。

支持 Manifest V2/V3 中 WebKit 已实现的能力；不支持从 Chrome 网上应用店直接安装，也不验证本地 CRX 的发布者签名。请只安装可信来源。Chrome 专属或宿主尚未接入的 API 不保证可用。

可用 `make debug` 后运行 `python3 tools/validate_web_extensions.py` 验收（需要本机 Chrome 打包 CRX 测试夹具）；加 `--original /path/to/chrome-switch-user` 可额外验证原版弹窗，不调用远程签发接口、不切换真实账号。

## 编译与验证

使用已有 Swift 工具链，不依赖第三方 Swift 包。在项目根目录执行：

```sh
make build
make check
make ui-checks
make profile-checks
```

`make debug` 用于快速迭代，`make assets` 导出图标，`make format` 统一源码格式。三个库和命令行工具均在 `source/Package.swift` 中定义，完整模块关系和扩展位置见 [二次开发指南](docs/DEVELOPMENT.md)。

### macOS 密码与网站通行密钥

点一下网页里的用户名或密码框，在顶部菜单栏选择“填充pass → 从 Mac「密码」填入…”，然后在系统面板里选择登录项。系统选择器的默认快捷键是 `⌘⌥⇧\`，内置密码库使用 `⌘⇧\`，自定义按键会显示在菜单项旁。分屏时填入光标所在的网页。

Arc Replica 的 WebKit 标签页尚未接入 iCloud“密码”扩展。要像原版 Arc 一样在 GitHub 等登录框下自动列出本站账号，还需在浏览器内运行官方扩展，由它连接 macOS 的密码助手。macOS 15.5 起，Apple 在助手签名中限制了可连接的浏览器。通过浏览器名单接入时，需要 Apple 将该应用的签名身份随系统更新分发。[Apple 的密码扩展说明](https://support.apple.com/zh-cn/guide/passwords/mchlf7ac261e/2.0/mac/26) · [Apple 的浏览器接入规则](https://github.com/apple/password-manager-resources#how-apple-uses-web-browser-extension-distribution-information)

准备以自己的浏览器身份申请名单时，可以设置 `ARC_REPLICA_SIGNING_IDENTITY` 为本项目 Apple 代码签名证书的 SHA-1 指纹，然后运行 `make build`。本机 macOS 26.6.2 的隔离检查能加载 Apple 官方 Firefox 扩展 3.4.0 的后台和弹窗，同时测出 WebKit 缺少该扩展调用的标签替换事件。真实登录框的账号建议和回填仍待接入。[扩展兼容性实测](analysis/icloud-extension-runtime.json)

项目已有的实验性 ArcCore 标签页能提供这个事件。`make native-ui-checks` 会在临时 Profile 中加载只访问一个本地登录表单的测试扩展，验证它能订阅 `onTabReplaced` 并收到该页面的 `onCompleted`。正式接入仍需为 Arc Replica 自己的签名取得系统认可，并在实际使用的 Profile 中安装、配对 Apple 的官方扩展。[ArcCore 工作区实测](analysis/native-ui-checks.json)

要在任意网站使用钥匙串里的通行密钥，组织开发者账号的持有人需要为本项目的 App ID（默认 `local.arcreplica.browser`）申请浏览器通行密钥能力。获批后下载包含该能力的 macOS 描述文件，在本机钥匙串安装匹配的签名身份。[Apple 能力要求](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.web-browser.public-key-credential) · [申请入口](https://developer.apple.com/contact/request/macos-browsers-passkeys/)

```sh
ARC_REPLICA_PROVISIONING_PROFILE="/path/to/ArcReplica.provisionprofile" make build
```

打开生成的 `source/.build/Arc Replica.app`，在“设置 → 浏览器通行密钥访问”点击“申请访问通行密钥”。允许后，在网站登录页选择通行密钥，由 WebKit 和 macOS 处理网站的认证请求。[WebKit 的通行密钥流程](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers)

`build_app.py --debug` 用于快速迭代。`validate.py` 启动随机端口的本地 HTTP 夹具，并运行真实 `.app` 的测试入口；会话文件位于临时目录，测试 Profile 使用随机标识。它验证网页 DOM、链接、后退、查找、菜单快捷键、Boost、Cookie 隔离、双窗格实际挂载和会话恢复。资源检查复用同一 JSON 检查记录器，覆盖系统图标、别名、图标导出和透明度；应用检查还核对资源确实从 app 包内加载。结果见 [核心检查](analysis/core-checks.json)、[设计资源检查](analysis/design-checks.json)、[应用集成检查](analysis/integration-checks.json)。

普通会话默认保存到 `~/Library/Application Support/ArcReplica/session.json`，同目录有 `.backup`；开发测试可以设置 `ARC_REPLICA_STATE=/独立路径/session.json`。

原 Chromium 用户数据已独立复制到 `~/Library/Application Support/ArcReplica/Chromium/User Data`，不进入交付包。复制工具默认复用已有副本，不根据原 Arc 的后续变化覆盖它；只有显式 `--refresh` 才备份并重新继承。说明见 [独立 Profile 副本](analysis/INDEPENDENT-PROFILE.md)。

## 本轮优化与扩展验证

实现边界和当前验收进度见 [优化记录](docs/OPTIMIZATION.md)，当前检查的汇总见 [验收报告](analysis/optimization-validation.json)。系统授权后的独立 Chromium 副本已通过 Cookie 读取、落盘、正常退出及原 Arc 数据不变检查。`BrowserSession` 隔离渲染实现；Core 的 ID/侧栏/历史索引只存在于内存，不改变原 ID 和会话格式。

- `python3 tools/validate_runtime.py --tools` 在隐藏窗口检查「工具」菜单、文本输入、二维码回读和独立剪贴板上的转换结果。
- `make runtime-checks`：窗口、分屏缓存、命令和 Profile 上下文。
- `make download-checks` 在本地网页实际点击链接，验证登录后跨站重定向的 ZIP 下载、⌘ 点击和固定标签预览，并核对文件名、保存内容、弹窗表单及关闭标签或退出后的续传。
- `make native-ui-checks`：在临时应用内使用本机框架验证工作区原生后端，仅允许临时 Profile 和 loopback 网页。
- `make performance-checks`：100/500/1000 标签的合成模型基准。冷查询包含索引构建，缓存查询单列；这些数据不等同于实际页面响应时间。
- `python3 tools/validate.py --page-input-latency --foreground` 通过 macOS 打开应用，测量从启动、切换 Space 到目标网页输入框实际写入文字的耗时。[逐轮对照结果](analysis/workspace-page-input-2026-12-04.json)
- `python3 tools/validate.py --sidebar-tab-latency --foreground --immediate-input` 实际点击同一 Space 的左侧标签，验证紧接着敲的首字进入目标网页。去掉 `--immediate-input` 可测等到获焦后的输入耗时。

侧栏优先显示自定义图标或 emoji。打开网页时，WebKit 读取页面声明的网站图标，也能使用站点根目录的 `/favicon.ico`。普通标签、固定项、收藏和归档共用本地图标缓存，重启后仍可显示。尚未打开的页面可复用独立 Chromium 副本或同一来源的已缓存图标。缓存按 Profile 隔离，使用独立网站存储的 Space 也各自缓存。

## 逆向证据与继续研究

| 内容 | 文件 |
| --- | --- |
| 样本哈希、签名、依赖、资源清单 | [analysis/bundle.json](analysis/bundle.json) |
| 10,981 个 Swift 名义类型描述及字段 | [analysis/swift-types.json](analysis/swift-types.json) |
| 302 条内嵌源文件路径线索 | [analysis/source-paths.json](analysis/source-paths.json) |
| 字符串地址、ARM64 引用和函数边界 | [analysis/string-references.json](analysis/string-references.json) |
| 22 个目标函数的实际指令 | [analysis/disassembly/](analysis/disassembly/) |
| Ghidra 函数输出与成功清单 | [analysis/decompiled/](analysis/decompiled/) |
| 可在 Ghidra 继续打开的本机工程 | `analysis/ghidra/ArcAnalysis.gpr` |
| 模型、地址、实现映射与可信度 | [analysis/RECON.md](analysis/RECON.md) |
| 原版有、复刻版未迁移的功能方向与复用入口 | [docs/ARC-FEATURE-GAPS.md](docs/ARC-FEATURE-GAPS.md) |
| 可推广到其他原生应用的方法 | [analysis/METHOD.md](analysis/METHOD.md) |

重做静态分析：

```sh
python3 tools/recon.py --app /Applications/Arc.app
python3 tools/disassemble.py
python3 tools/run_ghidra.py
```

`recon.py` 仅读取应用安装包，不读取浏览记录、Cookie、登录信息或用户 Profile。提取的原始 ARM64 样本在本机 `analysis/Arc.arm64`，不进入交付压缩包。`run_ghidra.py` 需要 Ghidra 与 JDK，可用 `--ghidra`、`--jdk` 指定；本机准备的工具在 `.tools/`，下载来源和 SHA-256 记录在 `TOOLCHAIN.lock.json`。

独立核对现有 Arc 配置：在 `source/` 中运行 `swift run -j 4 ArcConfigTool`。它输出计数与核对结果；只有显式传入 `--state-output /独立路径/session.json` 时才写出会话。`--source /另一个Arc配置目录` 可用于离线备份和测试。

从源码压缩包重新准备分析工具时，先运行 `python3 tools/bootstrap_ghidra.py`；它把锁定版本的 Ghidra、JDK 和本机构建的 ARM64 反编译器全部放在项目 `.tools/` 中。应用自身的构建不需要这些工具。

## 交付

- [源码与分析压缩包](artifacts/ArcReplica-source-and-analysis.zip)：独立源码、分析结果、自动化脚本；不含原版可执行文件、Ghidra 安装包和构建缓存。
- [应用压缩包](artifacts/ArcReplica-macos-arm64.zip)：编译后的独立原生应用。
- [校验和](SHA256SUMS)：验证交付文件。

压缩包是生成时的发布快照；本轮源码以 `make build` 构建。验证最终 app 后用 `make package` 更新交付件。独立实现采用 [MIT 许可证](source/LICENSE)，原始分析材料的归属见 [NOTICE](NOTICE)。
