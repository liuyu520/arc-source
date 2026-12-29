# WebKit 网页加载排障

适用于 Arc Replica 已提交地址，但页面持续白屏、加载进度反复或网址打不开。页面能画出内容，只是顶端或其他边缘被裁掉、滚不到文档边缘时，看[页面边缘被裁切](#页面边缘被裁切)，不要按白屏或重定向循环处理。先确认浏览器实例及包内可执行文件路径。核对构建产物和当前安装副本的 SHA-256，避免用新源码解释仍在运行的旧包。

## 从主框架导航定位故障

1. 用 `scutil --proxy` 只读核对系统代理，用有超时的 `curl` GET 检查目标响应状态及正文特征。HTTP 200 只能证明该请求收到了成功响应。服务端可能根据 User-Agent 返回不同正文，正文脚本也可能触发命令行重定向跟踪看不到的跳转。
2. 查看对应 `ArcReplica` 进程短时间内的 WebKit 日志，按主框架及同一页面筛选 `didPerformClientRedirectShared`、`didCommitLoadForFrame` 和 `didFinishLoadForFrame`。即使日志把 URL 标为私有，同一主框架连续提交和跳转也能提示循环。主框架已经提交时，优先检查响应与导航链。主框架从未提交时，沿实际地址输入或外链入口检查 URL 解析、`WebController.load` 和 WebKit 失败回调。
3. 怀疑浏览器标识时，在临时 `WKWebView` 中对同一个公开地址分别测试默认标识和 Safari 兼容标识。保持其他配置一致，记录主框架跳转次数、最终 URL、标题和目标 DOM。已复现的百度首页案例中，默认标识收到 HTTP 200 及将 HTTPS 改成 HTTP 的脚本，连续跳转后仍是空白页。兼容标识对应的页面显示了首页和搜索框。对其他站点先复现差异，再选修复方案。

## 复用引擎配置

- 浏览器标识由 [WebKitBrowserEngine.configuration(dataStore:)](../../../source/Sources/ArcReplicaKit/Engine/BrowserEngine.swift) 统一配置。它用 `applicationNameForUserAgent` 追加 Safari 兼容标识，保留 WebKit 自己生成的平台和引擎字段。沿用调用方选定的数据仓库和 WebKit 的正常证书校验。
- [WebController](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 和 [DownloadCoordinator](../../../source/Sources/ArcReplicaKit/Engine/WebKit/DownloadCoordinator.swift) 都使用共用配置。新导航和下载重试共用当前标识。下载续传沿用 WebKit 的 `resumeData`，按下载记录选择 Profile 或指定站点的来源 Space。
- 复用 [HTTP 夹具](../../../tools/validate.py) 和 [集成检查](../../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift) 核对真实请求的 `User-Agent` 与 `navigator.userAgent` 一致，覆盖仅设置首个请求标头的回归。涉及下载配置时一并运行 `make download-checks`。

## 页面脚本或样式加载失败

主文档的外部脚本、样式或模块加载失败后，页面上的 `location.reload()` 或 `⌘R` 会从源站重新请求这次 HTTP(S) GET 及依赖。也可以直接用“浏览”菜单中的“从源站重新载入”（默认 `⇧⌘R`）。两种入口都在当前网页视图内刷新，保留网址参数、片段和当前登录会话。哪些失败算这一类，按 [动态分块加载失败](../../arc-chunk-load/SKILL.md)，不要在这里再写一套用户脚本。

排查时对照入口脚本实际导入的文件名、源站返回的状态和内容类型。另一浏览器可能缓存着一套仍可用的旧版本。用 [WebKit 集成检查](../../../tools/validate.py) 验证模块更新后页面按钮和工具栏都能加载新依赖，同时核对健康页面的普通刷新仍可复用缓存。

外壳已经画出、`about:srcdoc` 里的脚本因 nonce 被拒绝，或 `'strict-dynamic'` 下页面自己插入的脚本报 `Failed to load Stripe.js` 时，按 [内容安全策略里丢掉的 nonce](../../arc-srcdoc-scripts/SKILL.md)。不要在这里再写一套 nonce 传递，也不要放宽内容安全策略。`interactive-widget` 不被 WebKit 认识，不是这个故障。

## 请求头里的非 Latin-1 字符

页面外壳已经画出、接口却因头值报 `Type error`、「网络异常」或「网络拥挤」（网关通用 400 页面）时，按 [请求头非 Latin-1](../../arc-request-headers/SKILL.md) 处理。那不是连接失败，也不要在这里再写一套头值规则。

## 网页链接与附件下载

网页能打开但点链接没有反应时，先按用户实际操作复现。记录来源标签是否固定、普通点击还是 ⌘ 点击、预期打开页面还是保存文件。只有截图时，协议名通常足以选择夹具。HTTP(S) 附件可能先经过登录校验和跨站重定向，测试用合成 Cookie 和签名参数即可。

| 观察到的现象 | 检查与复用入口 |
| --- | --- |
| 普通点击有效，⌘ 点击或固定标签跨站 Peek 失败 | 检查交接时是否把原请求缩成了网址字符串。将 `WKNavigationAction.request` 传给新标签或预览，保留 WebKit 按网页策略提供的 `Referer`，让目标网站数据仓库提供 Cookie。视图还没进窗口时的重试读 `replayRequest`，不要退回 `URLRequest(url:)`。主框架决定继续导航时，也把这份请求存进 `replayRequest`。普通链接继续走既有标签路由和去重。[WebController](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) · [BrowserStore](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) |
| 新窗口空白、弹窗稍后跳转失败，或表单在新标签中丢失内容 | 检查 `createWebViewWith` 是否返回使用 WebKit 所给配置创建的子视图。`BrowserStore.openPopup` 用 `installingPopup` 避免在这次回调里先装一页再拆掉。来源页留到子页面提交非 `about:` 文档后再 `revealPopup`；在返回句柄之前拆掉来源页会取消 `window.open` 之后的 `setTimeout`。已打开的同一地址只选中原标签并返回 nil，不要再开一个视图。`window.open('')` 需要立即取得窗口句柄，表单需要由 WebKit 投递原始 POST。保留来源 Profile、Space 或私密存储。不要把 `javaScriptCanOpenWindowsAutomatically` 改成总是允许。[WebController.openPopup](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) |
| 附件被显示为网页，或下载开始后原页出现错误 | 分别检查导航动作的 `shouldPerformDownload` 和响应的 `Content-Disposition`。即使 MIME 可显示，处置类型为 `attachment` 也应下载。带下载意图的 `blob:`、`data:` 和服务器附件都交给现有 `DownloadCoordinator`。WebKit 将导航交给下载时可能回报策略中断，沿用按错误域和错误码判断的 `isNavigationCancellation`。[DownloadCoordinator](../../../source/Sources/ArcReplicaKit/Engine/WebKit/DownloadCoordinator.swift) · [BrowserEngine](../../../source/Sources/ArcReplicaKit/Engine/BrowserEngine.swift) |
| 文件已保存，原页却被空白预览或标签挡住 | 核对下载是否来自这个 Peek 或子窗口的首个主框架响应。还没有已提交页面时收起对应空视图；从已经显示的预览页下载附件时保留该页。用 Peek 的 ID 或子标签的 opener 定位，避免关掉用户刚切换到的页面。 |

从项目根目录构建当前工作树后运行 `make download-checks`。[HTTP 夹具](../../../tools/validate_downloads.py) 在来源主机检查登录 Cookie 和来源头，再跳转到另一回环主机检查签名参数和 Cookie 边界。[DownloadUIRunner](../../../source/Sources/ArcReplicaKit/Diagnostics/DownloadUIRunner.swift) 向应用窗口发送鼠标事件，核对保存的文件名、字节和点击后仍显示的页面。改动 Peek 时成对验证跨站附件和普通 HTML，并覆盖要求发送来源与 `noreferrer` 两种链接。自动检查以临时目的地接收文件；若故障指向系统保存面板，还需单独观察面板。仅验证了夹具时，交付说明写清原站链接的实测范围。

## 指定站点按 Space 隔离 Cookie

- **仅指定站点例外。** 同一 Profile 的不同 Space 默认共用 Cookie；不同 Profile 仍相互隔离。复刻版仅对 [BrowserStore.isolatesWebsite](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 列出的协议和完整主机名启用 Space 隔离。「设置 → Spaces 与 Profile → Profile 设置 → 按 Space 隔离 Cookie」按 Profile 保存 `spaceCookieSites`。仅开启「含子域」时扩展到该域名下的子域。再增加或删掉一个站点时按 [跨 Space 的站点 Cookie](../../arc-space-cookies/SKILL.md)，不要在这里抄第二份主机名单。此规则只用于 WebKit，不推广到原版 Arc 或实验 ArcCore。
- **复用持久化存储。** 普通页面继续用 `dataStore(_:)`；命中时用 `websiteDataStore(profileID:spaceID:)`，由 Profile 和 Space 的稳定 ID 生成独立的持久化标识，不按显示名称、不用临时存储。WebKit 切换的是整个网站数据仓库，而非只替换 `Cookie` 请求头。不要把旧的共享 Cookie 复制进各 Space，也不要清除原 Profile 存储；已有用户首次使用时须在各 Space 分别登录。此例外不改变[按 Profile 管理的 Cookie 续期和清理](credentials-and-passkeys.md#登录-cookie-续期站点按-profile)。
- **沿入口核对存储与来源。** [WebController](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 在直接加载或主框架导航跨越边界时更换 `WKWebView`，保留标签控制器；离开例外站点时回到原 Profile 存储。跨边界重放 GET／HEAD 前移除旧 `Cookie` 标头，让新存储附带自己的 Cookie；不盲目重放 POST 等请求。不要据此宣称独立隔离任意 iframe 或子资源请求。普通标签用所属 Space，共享 Favorite 用当前同 Profile 的 Space；Peek 和 Little Arc 传递来源 Space。目标站点的打开计划不能复用另一个 Space 的普通标签，其他站点仍沿用原去重行为。
- **下载沿用发起时的存储。** [DownloadCoordinator](../../../source/Sources/ArcReplicaKit/Engine/WebKit/DownloadCoordinator.swift) 依据下载记录中的 `isolatedWebsiteSpaceID` 选择存储，不看重试时激活的 Space。缺少来源 Space 的旧目标站点记录不得回退到共享 Cookie，应提示用户在目标 Space 重新发起。

在已构建的版本上运行 `python3 tools/validate_runtime.py --space-cookies`，以无头模式验证设置渲染、保存、切换和撤销。需要验证重启后的持久存储且允许可见测试时，沿用[脚本](../../../tools/validate_cookie_lifetime.py)及[应用内检查](../../../source/Sources/ArcReplicaKit/Diagnostics/CookieLifetimeCheck.swift)的 `space-isolation` 阶段：两个 Space 必须属于同一临时 Profile，用回环 HTTP 服务实际接收 `HttpOnly` Cookie，分别核对账号、重启后持久性、普通站点仍然共享、重定向发往目标的每笔请求都没有带错 Cookie。生产规则的协议、主机和端口边界单独检查，不访问配置中的公网主机。不以当前页面显示正确代替服务端请求检查；不将本地测试包通过视为已安装或已验证真实站点。涉及窗口或下载路径时再跑 `make runtime-checks` 或 `make download-checks`。

## 页面边缘被裁切

页面已经画出内容，但可视区域切掉文档的一边，再往那边滚也到不了。滚动位置可以已经是 0。这和白屏、重定向循环不是同一类故障。

主窗口使用 `.fullSizeContentView` 和透明标题栏。工具栏、查找栏和侧栏都在页面视图外面，并不覆盖网页。主窗口、分屏、Little Arc 和 Peek 共用 [BrowserPane](../../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) 的 `WebSurface`。实验内核的 `NativeSurface` 是同一宿主的子类。

两类原因会叠在一起，底边和左右与顶边同一处理，不要只补顶边：

- 子视图只把宽高标成随父视图变化，又锚在非翻转坐标系的底边。侧栏拖动、分屏、窗口缩放或视图离开再挂上时，只要有一次没走 autoresize，页面就会高出裁切区，多出来的一截被 `clipShape` 切掉。文档顶端画在这块外面。
- WebKit 默认打开 `_automaticallyAdjustsContentInsets`。某一帧页面还压在标题栏上时，顶边内边距会留下；macOS 26 上四边是 `obscuredContentInsets`。滚动进不了被当成挡住的区域。

复用 [PageSurface.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)，不要再写一套视口修正：

- `PageSurfaceView` 是翻转的，裁切子视图，`safeAreaInsets` 恒为零。`layout`、`resizeSubviews`、`viewDidMoveToWindow` 和 `viewDidEndLiveResize` 把每个直接子视图钉在 `(0, 0, bounds.width, bounds.height)`。`WebSurface.updateNSView` 把 `needsLayout` 留到下一轮主队列，避免这次布局发生在 SwiftUI 正在启动 `.task` 的同一轮。
- `PageWebView` 在 `layout`、`viewDidMoveToWindow`、`setFrameSize` 里只调用 `scheduleEdgeReveal`，下一轮再跑 `PageViewport.revealAllEdges`，同一轮多次请求合并成一次。macOS 26 不再写 `_automaticallyAdjustsContentInsets` 和 `_topContentInset`，只在 `obscuredContentInsets` 非零时清成 0。更早的系统仍写这两个私有键，但必须先确认 setter（`set<Key>:`）存在；键名本身的 `responds(to:)` 会误报，接着 `setValue:forKey:` 抛出 `NSUnknownKeyException`。只清理这个网页内部、深度有限的 `NSScrollView` 内边距，不要改外层滚动视图，也不要改 `contentOffset`。
- `WebController.makeWebView` 返回 `PageWebView`，表面是 `PageSurfaceView`。`attachWebView` 挂上视图后同样只预约校正，不在当前轮写 inset。更换网站数据仓库后的新视图仍走这条路径。扩展选项页用 `PageWebView`。`DownloadCoordinator` 里不显示的 `WKWebView` 保持原样。查找栏继续浮在页面上，不要为它再加 inset。

不要为了露出顶端而在每次布局里把滚动位置打回 0。几何修复不能用导航日志或「私有键现在是 0」代替；确认时沿用[源码安装](source-installation.md)，在实际窗口里缩放、拖动侧栏和打开分屏，核对四边都能滚到。源码改动不等于正在运行的应用已经换上这个行为。应用一点就退出时先看[一打开就退出](#一打开就退出)，不要把它当成裁切。

## 一打开就退出

图标一点就消失，或 `--integration-test` 在打开页面后立刻结束，先看应用自己写的文本日志，再看最新的 `~/Library/Logs/DiagnosticReports/ArcReplica-*.ips`，并核对崩溃进程路径是不是正在运行的那一份。正常启动的日志在 `~/Library/Logs/Arc Replica/Crashes/crash-<pid>-<启动时刻>.log`；带 `ARC_REPLICA_STATE` 的检查写到该会话目录的 `Crashes/`。日志里有信号或未捕获异常、调用栈，以及启动、退出、命令和导航来源。导航只记协议、主机和端口，不记路径或查询。`SIGKILL` 写不出栈，下次启动会把没收尾的 `session-*.log` 归档为 `unclean-*.log`。系统 `.ips` 不能用这份文本代替，文本也不能代替 `.ips`。空的临时会话可以一直活着，只要还没有挂上网页。先按发生时机和异常信息分流。运行一段时间后才出现的执行器崩溃，尤其是带 HIE 线程的报告，先看[挂起与恢复期间的崩溃](../../arc-background-activity/SKILL.md#挂起与恢复期间的崩溃)。

- `NSUnknownKeyException`，`PageWebView` 的 `setValue:forUndefinedKey:`，键是 `_automaticallyAdjustsContentInsets`。按上一节处理私有键，不要用键名的 `responds(to:)` 当写入许可。
- `SIGABRT` / `SIGTRAP` / `SIGSEGV`，栈在 `Task.immediate` → `isMainExecutor`，日志可能是 `Attempt to use unknown class`。同一轮里不要改 SwiftUI 状态或 WebKit inset。工具栏宽度的 `onPreferenceChange`、扩展的 `invalidateAppearance`、页边校正和 `needsLayout` 都改到下一轮主队列。`PinDragSession` 和扩展弹窗锚点不是 `ObservableObject`，不要做成 `@StateObject`，否则会被当成 `.task` 的执行器。
- `The WKWebView is suspended` 要查挂起状态和 Objective-C 异常边界。`closure argument passed as @noescape` 要查异步 block 的逃逸声明。两者都见[网页活动与挂起](../../arc-background-activity/SKILL.md)。

进程还能活几分钟、这段时间没有新的崩溃报告，只说明没有复现「一启动就退出」。这不等于四边已经能滚到，也不等于扩展图钉或 `python3 tools/validate.py --app '/Applications/Arc Replica.app' --foreground` 已通过。没有夹具服务器时集成检查打印的失败数，不能当成崩溃已修好。三项要分开写。

## 网页右键检查元素

- **区分远程检查与应用内菜单。** `WKWebView.isInspectable` 允许 Safari 连接检查，但单独设置它不会启用本地网页右键菜单的 `Inspect Element`。在 [WebController.makeWebView](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 创建视图前，为该视图的 `WKPreferences` 启用 `developerExtrasEnabled`，让 WebKit 自己生成菜单并处理右键命中的元素。沿用原有 `isInspectable` 设置；不重建菜单、不按当前选中标签转发，也不把设置放到下载视图共用的配置中。WebKit 更换网站数据仓库后也通过该入口创建页面视图。
- **保留兼容性保护。** `_setDeveloperExtrasEnabled:` 是 WebKit 私有 selector，先用 `responds(to:)` 检查，再经 KVC 写入；不支持时保留原生菜单，不强行调用。菜单标题由系统本地化，自动验收用 `WKMenuItemIdentifierInspectElement`，不要硬编码某一种语言的菜单标题。此实现不适用于侧栏菜单、原版 Arc 或实验 ArcCore。
- **检查项的样式。** 哪一行换成功能行、哪些行保持系统行，见 [网页右键的功能行](../../arc-web-context-menu/SKILL.md)。不要在这里再写一套芯片或标识。
- **验收右键和快捷键能操作同一个检查器。** 现有工作区夹具会在已挂载的分屏网页上打开 WebKit 菜单，点击检查项，观察对应检查器可见，再用改绑的快捷键关闭。涉及按键路由或面板尺寸时，按停靠和独立窗口分别验证。[窗口验收](../../arc-web-context-menu/SKILL.md#窗口验收)

## 验证实际安装版

涉及本机安装时沿用[源码安装](source-installation.md)中的签名、暂存替换和安装包指纹核对。对实际安装路径运行回归检查，再用目标网址及另一个普通 HTTPS 页面确认真实渲染。核对预期 HTTPS URL、标题、加载完成和页面关键内容，留意短时间内有无重复跳转。

桌面观察工具不可用时，可复用 [AppDelegate 的 `--capture` 入口](../../../source/Sources/ArcReplicaKit/Application/AppDelegate.swift)。在临时 `ARC_REPLICA_STATE` 中准备选中目标页的合成会话，使该页使用独立的测试 Profile。将 `installed_executable` 设为已核对的安装包可执行文件，`test_state` 和 `capture_path` 指向本轮的临时路径。

```sh
ARC_REPLICA_STATE="$test_state" "$installed_executable" --capture "$capture_path"
```

该入口在启动约两秒后截图一次，应用随后继续运行。截图时仍在加载的话，结合临时会话里的完成记录和独立的 DOM 验证判断结果。结束本轮测试时只退出对应的测试进程。截图留在临时目录。若原会话也需要验收，可正常启动正式应用，并核对该次启动后目标页的新完成记录。
