# 系统密码、通行密钥与浏览器授权

适用于资料库密码保存、网页回填、Mac「密码」选择器和浏览器通行密钥授权。内置库以当前源码和本地回归验收为准，系统接口查 Apple 官方文档。

## 先区分目标

| 目标 | 不能与它混淆的行为 | 完成证据 |
| --- | --- | --- |
| 网页内自动提示本站账号 | 聚焦输入框、恢复 Cookie、网页脚本可用 | 真实 HTTPS 登录页显示凭据候选，经用户授权后实际填入用户名和密码 |
| 从菜单选取密码填入网页 | 打开完整“密码”应用、菜单项仅可见 | 菜单命令和快捷键分别唤出前台系统选择器。验证实际回填时，由用户选择测试登录项并确认目标表单收到预期字段 |
| 通行密钥登录 | 页面存在 WebAuthn API、权限字符串写进签名、系统列表有开关 | 网站发起请求，系统完成认证，网站接受响应并进入已登录状态 |
| 浏览器通行密钥访问授权 | 普通密码回填、应用自己的设置页、URL scheme 注册 | macOS 返回正式授权状态，并在对应系统列表确认实际应用身份和开关 |
| 本机安装可用 | 编译通过、签名完整、打开旧备份 | 安装路径上的新二进制通过对应检查，正常启动且实际进程路径与之匹配 |

GitHub 的“partial passkey support / Authentication failed”只能作为网站通行密钥失败的线索，不能单凭截图断定所有密码回填问题都来自同一权限。

若截图显示用户名框已获得焦点、下方没有账号候选，先核对登录表单的 `autocomplete="username"` 和 `autocomplete="current-password"`，再确认原版的候选来自哪个密码管理器。macOS 为支持的第三方浏览器提供 iCloud“密码”扩展。当前 WebKit 标签页没有加载此扩展，独立 Chromium 副本中的设置也不会为 WebKit 安装扩展。应用的 `ASAuthorizationPasswordProvider` 请求没有第三方网站域名参数。验证时记录候选是否出现、选中后两个字段是否填入即可，使用测试账号并避免输出字段值。[Apple 的浏览器扩展说明](https://support.apple.com/zh-cn/guide/passwords/mchlf7ac261e/2.0/mac/26) · [密码授权请求](https://developer.apple.com/documentation/authenticationservices/asauthorizationpasswordprovider)

若需要登录框下方自动列出本站账号，分别检查官方扩展的后台脚本是否在当前内核运行、浏览器能否通过系统助手的父进程签名检查，以及用户是否在官方配对界面完成授权。

macOS 15.5 起，Apple 将认可的浏览器条件签入 iCloud“密码”扩展助手。用 Apple 公布的只读命令查看本机版本的条件，再与当前安装包的签名身份和有效 entitlement 对照。上游数据合入后还需要系统分发更新。本机 macOS 26.6.2 的条件包含已授予浏览器通行密钥能力的分支，以及特定浏览器签名标识和团队的分支。前者可以满足助手的一项启动条件，普通密码仍由官方扩展处理。按名单申请时，可用现有构建脚本的 `--signing-identity` 指定自己的团队证书。[Apple 的接入说明与核对命令](https://github.com/apple/password-manager-resources#how-apple-uses-web-browser-extension-distribution-information)

## 内置密码库保存与站点范围

「资料库 → 密码 → 新增登录」的「保存」灰显时，检查 [CredentialEditor](../../../source/Sources/ArcReplicaKit/Features/Library/PasswordsView.swift) 解析出的站点、密码是否为空，以及 `vault.error`。如果调试版已通过而用户窗口仍复现，优先比对当前进程路径与构建版、安装版的二进制 SHA-256。[源码安装](source-installation.md#确认目标与构建)

- 编辑器、密码库和 WebKit 共用 `CredentialSite`。仅在地址开头识别协议，查询参数里含绝对 URL 的裸主机仍按 HTTPS 解析。来源保留协议、主机、非默认端口，并按 WebKit 的形式规范化 IPv6。回归覆盖 IPv6 全写、缩写及 IPv4 映射格式，旧条目读取时保留各自的 ID 和内容。[Credential.swift](../../../source/Sources/ArcReplicaCore/Domain/Credential.swift)
- 远程 HTTP 支持手动保存及显式回填。`.fillPassword` 经 `suggestCredentialFill()` 和 `credentialTarget(manual:)` 选择目标，由 `Credential.available` 按完整来源和 Profile 核对候选，再复核窗口与文档。自动填入和网页提交捕获限 HTTPS 和本机 HTTP 例外。旧的无作用域条目沿用手动匹配，在编辑时改变来源或启用绑定开关可绑定当前 Profile。[BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) · [WebController+CredentialFill.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+CredentialFill.swift)
- 复用 [CredentialChecks](../../../source/Tests/ArcReplicaCoreTests/CredentialChecks.swift) 验证 IPv4、方括号 IPv6、域名、默认与非默认端口、无效输入，以及协议、端口、Profile 改变时的候选匹配。再构建调试版并用 `python3 tools/validate.py` 跑 [IntegrationRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)。其中 `Password editor saves a scoped HTTP login with a nondefault port` 通过 [RuntimeUIRunner.addPassword](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift) 真实点击「保存」并重新读取加密库，`Remote HTTP requires a password command to fill the actual login form` 复用本地 HTTP 夹具，在自动回填未执行的情况下验证手动命令确实填入两字段。夹具使用临时会话、随机钥匙串服务和合成账号。

## 登录项编辑冲突与回填写入

- 资料库编辑和网页确认共用 `CredentialStore.save(_:replacing:)`。账号由规范化来源、Profile 和用户名的原始 UTF-8 字节确定，`Admin` 与 `admin` 可以并存。新增同账号或把条目改成已存在的账号时提示冲突。已有重复项仍可按 ID 编辑同一账号，网页提示只有在唯一匹配时才选定要更新的条目。[CredentialStore.swift](../../../source/Sources/ArcReplicaKit/State/CredentialStore.swift)
- 打开编辑器或捕获网页登录时记录原条目快照，提交时比较 ID 和 `hasSameEdit(as:)`。条目被修改或删除时保留草稿并显示错误，重新读取库时继续使用原快照。磁盘写入在同一文件锁下比对上次读取与当前的库版本，只有编辑内容一致时才合并并发的 `lastUsedAt`。[PasswordsView.swift](../../../source/Sources/ArcReplicaKit/Features/Library/PasswordsView.swift) · [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) · [CredentialVault.swift](../../../source/Sources/ArcReplicaCore/Persistence/CredentialVault.swift)
- 手动回填成功后，`CredentialStore.touch` 更新内存排序并交由 `CredentialVault.scheduleUse` 批量写入。`lastUsedAt` 可缺省，`updatedAt` 仍表示编辑时间。后台任务先尝试读取钥匙串密钥，再尝试获取非阻塞文件锁，读取最新密文并按 ID 合并仍存在条目的最新使用时间。失败时可在下次使用或退出重试。正常退出先确保会话保存成功，再限时等待 `flushUses`。[CredentialVault.swift](../../../source/Sources/ArcReplicaCore/Persistence/CredentialVault.swift) · [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- 用 `make core-checks` 复验批量写入保留最新时间、仅使用时间并发变化时仍可编辑、排队写入后删除的条目不会恢复。用 `python3 tools/validate.py` 验证用户名区分大小写、新增与改名拒绝覆盖、回填后已打开的编辑器仍可保存，以及重读后旧草稿仍被拒绝。退出路径有改动时，加跑 `make download-checks` 覆盖真实退出。[CredentialChecks](../../../source/Tests/ArcReplicaCoreTests/CredentialChecks.swift) · [IntegrationRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)

测量回填后的写入开销时，用相同的优化构建设置、合成数据量和暖机条件比较主线程 `touch` 的 p95。计时结束后另行刷新队列并重新读取临时库，核对使用时间确实落盘。报告写明数据量和计时范围，网页填表与后台加密耗时另测。[运行时性能测量](runtime-and-performance.md#索引测量与检查选择)

## 复刻版内置凭据库：排查双字段回填

先问清来源：内置 `CredentialStore`、Mac「密码」选择器和通行密钥是三个不同入口。只处理内置回填时，不改系统授权或签名，也无需查看个人登录项。

1. 顺着「保存 → 重新读取 → 按来源和 Profile 选出候选 → 识别表单 → 填入 → 网页读取结果」逐步检查。`probeLoginForm()` 的结果用于判断是否找到密码输入框，实际字段值通过表单验收确认。
2. 检查 [WebController+CredentialFill.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+CredentialFill.swift)：区分目标 DOM 元素与 `callAsyncJavaScript` 传入的字符串。`pair.user`、`pair.password` 是写入目标，`username`、`password` 才是值；保持参数传递，不拼接密码到脚本。保留原生 setter 及 `input`、`change` 事件。
3. 用 [IntegrationRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift) 和本地 HTTP 登录页验收：随机钥匙串服务名、临时加密库、合成账号；填入**重新读取后选中的候选**，而不是另传一组常量。在网页内比较两个字段，只返回布尔值，不把字段正文写入日志。结束时仅清理本次创建的库和钥匙串条目。

从当前源码构建调试版，再运行 `python3 tools/validate.py`，核对回填用例及本次可执行文件指纹。若构建失败、授权被阻断或没有生成新报告，只记录实际到达的步骤；不能引用上一次标签复用通过的报告证明回填成功。

### 旧密码库与集成测试

现存密文先用 v2 密钥读取，必要时验证 v1。只有成功解密旧库才迁移，并保留权限为 0600 的原始密文备份。钥匙串锁定、拒绝访问或密文异常时，保留文件和密钥，在资料库解锁后重新读取。macOS 的默认 ACL 信任创建条目的应用，重新签名可能需要重新授权。集成测试使用随机服务及临时会话，结束时清理本次服务。

### 多标签保存提示与账号选择

- 双标签登录夹具出现 `Frame load interrupted` 时，先定位最后通过的断言。每次合成登录提交都复用 `IntegrationRunner.submitFixtureLogin`。它先等待来源页 `Fixture One` 加载结束，再用 `navigation` 等待提交的回调。随后等同一 WebView 的 `isLoading` 为假、路径为 `/two` 且标题为 `Fixture Two`，才开始下一次导航。页面标题和保存提示都可能先于重定向完成出现。[提交夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift) · [本地 HTTP 重定向](../../../tools/validate.py)
- 登录表单提交时，沿用 `offerCredentialSave(_:from:)` 将请求放进 `pendingCredentialSaves[page.id]`。同一标签的新提交可以更新自己的提示。切到别的标签或回收后台渲染器时保留原提示，关标签、挂起、切换该标签的 Profile 或释放临时页面时清掉对应条目。保存使用提交时捕获的 origin，登录重定向后的地址可能已经不同。待确认的登录信息只留在内存中。[BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- 保存按钮把当时的请求和页面交回 Store，由它核对请求 ID、Profile 和 `credentialWindow`。保存浮条的回车若绑定为窗口默认动作，分屏中的另一侧也可能触发保存。手动选择账号同样传回原请求，填入前再用 `CredentialTarget` 核对窗口、页面、文档和 origin。[提示按钮](../../../source/Sources/ArcReplicaKit/Features/Browser/CredentialPromptOverlay.swift) · [WebKit 页面校验](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+CredentialFill.swift)
- 用 `python3 tools/validate.py` 的隔离登录页验证。让 A、B 先后提交，再让 B 重提，用 B 的旧提示尝试取消和保存，关闭 B，回到 A 确认。断言每步的提示归属和最终写入的账号。账号选择另测连续打开两次，再用第一次的请求填入或取消，第二次选择应继续可用。[IntegrationRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)

## 从现有密码库填入网页

用户选择保留菜单栏左侧的「填充pass」一级菜单。鼠标点标题展开菜单，再选“从 Mac「密码」填入…”。在网页登录框中按当前绑定的快捷键（默认 `⌘⌥⇧\`）可一步打开同一个系统选择器。两个入口共用 `systemFillPassword`。解锁、选择账号和插入均由 macOS 处理。排查系统入口时可单独核对「编辑 → 自动填充 → 密码…」。

macOS 26.6.2 上的 ad-hoc 构建已在隔离的 GitHub 登录页通过快捷键打开系统选择器，测试止于选择账号之前。

| 现象 | 优先检查的现有逻辑 |
| --- | --- |
| 菜单能用，快捷键无响应或设置提示的按键不对 | 菜单、命令面板和继承的按键共用 `.systemFillPassword` 及对应命令定义。用 `commandHelp(.systemFillPassword)` 显示用户当前绑定。见 [BrowserCommands.swift](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift)。 |
| 系统“编辑”菜单缺少自动填充 | 保留粘贴等标准 responder 动作，建好编辑菜单后再赋给 `NSApp.mainMenu`，让 AppKit 补入本地化菜单项。见 [AppDelegate+Menus.swift](../../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift)。 |
| 分屏填错一侧、加载完成后焦点跳走 | 从 `NSApp.keyWindow` 的实际第一响应者解析 `passwordController`，识别副窗格和临时预览。回退到已选标签时核对页面仍挂载在同一窗口且可见。挂载及导航完成后共用 [restorePageFocus()](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift)，保留其他网页或原生编辑框的焦点。 |
| 焦点从密码框跳回用户名，或误选注册表单 | 复用 `focusLoginField()`。保留已聚焦的登录框，自动找目标时按表单和 `autocomplete` 匹配，跳过新密码和一次性验证码。在隔离脚本环境中只处理焦点。见 [WebController+PasswordAutoFill.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+PasswordAutoFill.swift)。 |
| 快捷键已被处理，但选择器没出现 | 沿用同一文件的 `chooseSystemPassword()`。等待 WebKit 焦点稳定，再复核窗口、页面及 URL。通过 AppKit 的本地化字符串定位原生“密码…”项，展开它所属的子菜单，在菜单跟踪期间等该项启用并高亮，再调用一次 `accessibilityPerformPress()`。调用对象是本进程的菜单项，无需申请跨应用辅助功能权限。面板是否弹出以系统窗口为准。 |

## 通行密钥与网站数据

- [SettingsView.swift](../../../source/Sources/ArcReplicaKit/Features/Settings/SettingsView.swift) 中的 `BrowserPasskeyAccess` 负责签名能力预检和系统授权状态；设置页提供申请、刷新及打开系统设置入口。不要另建权限管理器或维护第二份“已授权”偏好。
- 预检用 `SecTaskCopyValueForEntitlement` 读取运行中进程的浏览器通行密钥 entitlement，用 `SecCodeCheckValidity` 核对 Apple 签发的团队签名。授权管理器由 `BrowserStore` 持有，关闭再打开设置可以继续观察同一次申请。
- 复用 `ASAuthorizationWebBrowserPublicKeyCredentialManager.authorizationStateForPlatformCredentials`。只有 `.notDetermined` 才申请 `requestAuthorizationForPublicKeyCredentials`；回调及应用重新激活后刷新。`.denied` 提示用户检查系统设置，`.authorized` 也不能直接报告网站认证成功。
- macOS 管理浏览器通行密钥访问列表。拒绝访问后可从设置页打开系统设置并搜索“通行密钥”。普通密码使用独立的“密码与自动填充”入口，系统自动填充设置由 `ASSettingsHelper` 打开。
- [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 中网站数据存储与系统凭据授权分开处理。不要宣称 `.default()` 自动连接 Safari 密码库，或仅凭 `forIdentifier:` 就断言不支持回填。不得为试验切换 Profile 存储并遗失现有 Cookie；必要迁移需单独设计及验证。

## 登录 Cookie 续期站点（按 Profile）

续期名单不决定 Cookie 的存储归属。指定站点的 Space 隔离是单独的 WebKit 导航规则；不要把 [站点存储例外](webkit-navigation.md#指定站点按-space-隔离-cookie) 并入续期名单，也不要把清理 Profile 存储当作清理 Space 存储。

- 模型是 [BrowserModels.swift](../../../source/Sources/ArcReplicaCore/Domain/BrowserModels.swift) 的 `LoginCookieSite`（host 校验、`includesSubdomains`、`matches(_:)`）。`BrowserProfile.loginCookieSites: [LoginCookieSite]?` 语义是 `nil` 用内置站点（`ProfileCookieLifetime.loginDomains`，含子域）、显式空列表停用续期；不要把 `nil` 当成"无站点"。
- 读写入口在 [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)：`loginSites(_:)`、`setLoginSites(_:for:)`、`clearLoginSite(_:for:)`。名单经 `change { }` 持久化；`state.didSet` 在 Profile 变化时对已有观察者调用 `configure`。沿用该观察者，使尚未完成的写入与清除操作仍由同一对象协调。停止续期保留已有 Cookie；主动清除按 Cookie 的域删除本地数据，不撤销服务端会话，也不能仅凭删除回调断言本站已登出。
- [ProfileCookieLifetime.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/ProfileCookieLifetime.swift) 每个持久化 store 一个观察者；`matches` 委托 `LoginCookieSite.matches`，不要在类内重写域匹配逻辑造成两套规则。续期回执按 store 的 `ArcReplica.CookieLifetime.v1.<identifier>` 存 UserDefaults，判断"已续期过"以回执为准，不以站点配置为准。
- 设置 UI 是 [ProfileSettings.swift](../../../source/Sources/ArcReplicaKit/Features/Settings/ProfileSettings.swift) 的 `CookieSites` 视图（添加、含子域开关、停止续期、清 Cookie）。「清除本站登录…」的确认框见[资料库设置里的删除确认](runtime-and-performance.md#资料库设置里的删除确认)。验收和诊断直接调用 `clearLoginSite`。改动后以 `store.loginSites(profile.id)` 返回值核验 UI 与存储一致。

### 审查与验收登录 Cookie

从项目根目录运行 `make debug`，再运行 `python3 tools/validate_cookie_lifetime.py`。沿用[本地 HTTP 夹具](../../../tools/validate_cookie_lifetime.py)和[打包应用内的 WebKit 检查](../../../source/Sources/ArcReplicaKit/Diagnostics/CookieLifetimeCheck.swift)：用临时持久化 Profile、合成账号和服务端返回的登录身份判定结果，不读取个人 Profile。下面是需要区分的边界，不是现有脚本全部覆盖的保证。

| 场景 | 怎样验收、什么算通过 |
| --- | --- |
| 清除范围 | 分别准备仅主机、父域共享和兄弟子域专属 Cookie，比较“仅此域”和“含子域”操作前后的实际请求。清除父域共享 Cookie 会影响子域；只清子域又可能保留父域登录。确认提示须与实际影响一致；另查 `co.uk` 等公共后缀能否误成覆盖多个独立网站的规则。 |
| 清除期间退出 | 清除多个 Cookie 时关闭最后一个窗口。区分可放弃的自动续期与用户明确要求的删除；若允许退出，重新打开同一测试 Profile，核对删除是否完成、无关站点是否保留。仅看到“会话已保存”不能证明删除完成。 |
| 停用后再次启用 | 先记下续期后的到期日；保留另一个启用的站点，移除目标站点并等一次扫描，再加回来。不让服务端重发 Cookie，原到期日应保持不变。这样才能发现仅按当前名单清理回执导致的重复续期。 |
| 直接退出与重试 | 复用 `run_quit` 和 `pressQuitChoice`。本地服务收到慢请求后发出标记并扣住响应，应用为可见标签命名，关闭最后一个窗口，在真实超时弹窗出现时核对已落盘的会话并操作按钮。每个分支使用独立临时会话。 |
| 并发切号与登出 | 同一 Profile 两个 WebKit 页面交错续期、A 切 B 和登出；从另一页及重开后的受保护页面核对身份。写前复读与 `setCookie` 并非原子操作；未观察到写入与登出重叠时，只报告本轮最终身份正确，不宣称竞态已消除。 |

退出分支按进程与服务器的观察判定。选“直接退出”时，驱动程序须在放行响应前观察到进程正常退出，重启后应看到命名标签，受保护页面返回未登录。选“重试续期”时，确认进程仍在等待，再让慢响应发出登录 Cookie；随后应正常退出，重启后标签恢复、受保护页面识别出账号且 Cookie 有持久到期日。AppKit 按钮的 `accessibilityPerformPress` 可能已生效却返回 `false`，以这些后续结果判断。排查偶发失败时，保留服务端收到请求和放行响应两个同步点；`web.isLoading` 及固定延迟都无法证明用户选择时服务端仍扣着响应。

审查报告分别标明「源码可确认」「真实复现」「尚未覆盖」。评估扫描开销时只记录次数、耗时和写入数；候选复读与退出检查也会扫描，不能将未写入的扫描一律计作浪费。

## 签名与安全边界

先按[通行密钥签名排障](passkey-signing-troubleshooting.md)只读核验用户实际启动的安装包。若截图是 `codesign` 请求使用 `privateKey`，不要把签名工具的钥匙串提示当作浏览器或网站授权。

项目默认沿用本地 ad-hoc、免公证选择。该选择用于本机运行，不代表获得 Apple 管理的浏览器能力。正式权限申请、开发者签名、配置文件、用户授权及公证是不同环节；遇到账号或证书前提缺失时如实报告，不自动改变分发方式。

最终用户无需开发者证书；需要获批的是发布者为 Replica 自身 App ID 签发的构建。若当前安装包缺少能力，又没有可验证的获批构建，报告阻塞，不让用户交出私钥、安装实验根或反复点击申请。

发布者获批后，用[现有构建脚本](../../../source/scripts/build_app.py)的 `--provisioning-profile` 与 `--signing-identity`，或对应的 `ARC_REPLICA_PROVISIONING_PROFILE` 与 `ARC_REPLICA_SIGNING_IDENTITY`，指定 Apple 签发的 macOS 描述文件及其允许的本机签名身份。受限权限不写入默认 ad-hoc 配置。网页 WebAuthn 沿用 `WKWebView` 的系统处理。[Apple 申请入口](https://developer.apple.com/contact/request/macos-browsers-passkeys/) · [WebKit 行为](https://developer.apple.com/documentation/authenticationservices/passkey-use-in-web-browsers)

分三层记录验收结果，不从前一层推断后一层：

1. 安装包具备受限权限、签名和描述文件匹配，且该安装包能正常启动。
2. 设置页显示系统返回的授权状态；仅在尚未决定时申请，已是 `authorized` 时无需再次弹窗。核对系统列表中的实际应用身份与开关。
3. 在目标网站用指定的通行密钥完成认证，由网站接受且当前 Replica 标签页进入已登录状态。外部浏览器、命令行授权或密码回填都不算这一步。

禁止以下“修复”方式：

- 为回填关闭系统安全机制，给 ad-hoc 包强加受限权限，或用本地信任修改代替 Apple 的能力授权。
- 自签描述文件，或复制其他浏览器的签名身份和描述文件。
- 修改系统授权数据库、伪造别的浏览器身份、使用私有绕过或网页脚本伪造完整 WebAuthn 支持。
- 记录实际密码、Cookie、凭据 ID、认证响应或私人网页正文到仓库或验证报告。

若历史操作已改过系统设置，只读核对 `sysctl -n kern.bootargs` 与 `nvram boot-args`，区分当前内核参数与下次启动参数；不能假设仍与历史输出一致。报告遗留风险，系统级撤销需单独明确范围和授权，不能把普通重装扩展为改启动参数。需要管理员权限且已获授权时，用系统管理员弹框，不索取聊天密码。

## 验证与报告

- **字段与窗格**。运行 `python3 tools/validate.py`。本地夹具覆盖同页登录、分步登录和注册字段，使用固定测试文本验证原生输入落在哪个字段，并检查副窗格能保留焦点。
- **系统选择器**。在可交互的 Mac 桌面运行 `python3 tools/validate.py --password-panel`。夹具先执行「填充pass」子菜单里的填入命令，再单独通过主菜单分发默认快捷键。每次都核对前台服务是 `com.apple.AutoFillPanelService`，且该进程拥有可见面板。取消后应保留原字段焦点，两个字段仍为空，表单也未提交。见 [IntegrationRunner.swift](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)。
- **真实账号填入**。需要验收此项时，在真实 HTTPS 登录页让用户选择测试账号，仅记录预期字段是否填入。若只观察到系统选择器，报告写到“面板已弹出”即可。安装版本的执行方式见[源码安装](source-installation.md)。

构建后可运行 `python3 tools/validate_runtime.py --icloud-passwords-xpi /path/to/icloud_passwords-3.4.0.xpi`。检查会核对 Mozilla 公布的安装包摘要，在隔离会话中启动 Apple 扩展的后台，加载弹窗，并从扩展自身检查导航事件。已授予导航权限时，本机 WebKit 能提供 `onCompleted`，但缺少这个版本扩展调用的 `onTabReplaced`。缺少接口时命令返回非零，详细结果在 `analysis/icloud-extension-runtime.json`。网页回填仍需通过真实登录页验收。[Apple 发布的原始安装包](https://addons.mozilla.org/firefox/downloads/file/5070185/icloud_passwords-3.4.0.xpi) · [Apple 的扩展 API 兼容说明](https://developer.apple.com/documentation/safariservices/assessing-your-safari-web-extension-s-browser-compatibility)

对照 Chromium 时复用 `make native-ui-checks`。测试在实际工作区的 ArcCore 页面上验证 MV3 扩展能订阅标签替换事件，并接收到空白登录表单的导航完成事件。测试扩展只请求 `webNavigation`，内容脚本限定到临时服务器的确切地址。这项结果可用于选择内核，系统助手认可签名、官方扩展配对和实际账号回填需要另外验收。[原生运行时工作区报告](../../../analysis/native-ui-checks.json)

1. 查看当前源码、构建签名、安装包、证书及相关系统状态；不要沿用历史哈希、版本号、授权状态或固定检查数量。
2. 复用 `RuntimeUIRunner` 检查实际构建产物。临时签名版应阻止权限申请。带描述文件的版本应显示系统返回的授权状态，仅在尚未决定时允许申请。自动检查期间只读取正式版本的状态。
3. 复用真实 WebKit 和原生窗口检查验证无回归，不用 mock 密码服务“证明”系统接入。安装验收见 [源码安装](source-installation.md)。
4. 真实凭据验证需用户在 macOS 授权 UI 参与；分别验证密码回填、系统列表、通行密钥登录，不自动点击安全授权或向聊天索取密码。
5. 报告分别列出：代码入口是否实现、安装版是否能启动、系统授权是否成功、真实网站是否认证成功。`codesign --verify` 只验证完整性，`identifier == nil` 只验证存储标识，普通网页测试全部通过也不能替代凭据验证。
6. 工具无法生成稳定工作区快照时，可将实际报告的可执行文件 SHA-256 与最终二进制再次核对；如限制持续，报告限制，不反复重跑相同检查或宣称快照通过。

## 官方文档

需要设计或调整接口时优先通过可用文档工具查最新内容；不可用时读取 Apple 官方资料及当前 macOS SDK 公开头文件，不以字符串扫描或私有符号推测权限流程。

- [浏览器中使用通行密钥](https://developer.apple.com/documentation/authenticationservices/authenticating-people-by-using-passkeys-in-browser-apps)
- [浏览器凭据管理器](https://developer.apple.com/documentation/authenticationservices/asauthorizationwebbrowserpublickeycredentialmanager)
- [浏览器公钥凭据权限](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.web-browser.public-key-credential)
