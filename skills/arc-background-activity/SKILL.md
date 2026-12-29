---
name: arc-background-activity
description: >
  在 arc-replica 维护 Tag 与「保持Active」的边界、标签页休眠回收、任务管理器和无头页面活动验收。
  处理别的应用已在前台、窗口被挡住或最小化时，网页进程和 GPU 进程仍持续占 CPU，
  或后台页面让已压缩内存反复解压。也用于打开页面后进程退出：栈在 callAsyncJavaScript，
  或 beginFreeze / invokeFreeze / setAnimationsPaused 报 closure argument passed as @noescape。
  也用于排查运行一段时间后主线程 SIGSEGV、swift_task_isMainExecutorImpl 与 HIE 吞异常线索。
  也用于 await callAsyncJavaScript、evaluateJavaScript 或 requestAnimationFrame 一直不返回，
  主线程停在最外层事件循环。
  用户提到 cmux 在前台、WebContent、GPU 辅助进程、内存足迹、解压量、The WKWebView is suspended、
  C++ exception handling detected、打开大网页后直接停在「网页进程已停止」，或问这项优化是否彻底完成时使用。
  只扩展现有的页面活动策略、渲染保持、整页挂起和脚本入口，不按网址或 PID 列例外，不改登录。
  源码写上不等于正在运行的进程已经降下来。
---

# 离开前台后的网页与 GPU

项目根目录是本文件所在目录的 `../..`。切页、命令栏和侧栏延迟仍看 [运行时与性能](../arc-replica-development/references/runtime-and-performance.md)。排查某个页面为什么仍在运行，先查它的保留原因。

## Tag、保持Active 与任务管理器

- 侧栏的 `toggleTabTag` 只调用 `toggleTag`。启动选项只决定是否将符合条件的 Tag 加入[预加载队列](../arc-replica-development/references/runtime-and-performance.md#启动后加载打了-tag-的网站)。添加或移除 Tag 时，保留用户独立设置的 `keepActive`。
- 单页保活走 `toggleKeepActive` 和 `BrowserTab.isKeptActive`。开启时复用 `preloadPages`，对现有页面立即重算活动策略。关闭后仍要检查[常驻网站](../arc-resident-websites/SKILL.md)、分屏、媒体和最近访问。回归时覆盖同时打 Tag 和开启保活、分别取消其中一项的情况。
- 「浏览 → 任务管理器」、命令栏和资料库共用 `tabActivity` 与 `LibraryPage.activity`。排查菜单派发时按 `browserCommand` 查找，避免依赖本地化标题。表格每 5 秒刷新，复用 `activityDetails` 读取现有会话，禁止为查询状态调用会创建页面的 `controller(_:)`。[TabActivityView.swift](../../source/Sources/ArcReplicaKit/Features/Library/TabActivityView.swift)
- 「已关闭」看固定页的 `suspended`，「已回收」看本次会话的 `evictedTabIDs`，其余缺少控制器的页面显示「未加载」。预计休眠和可回收时间按当前访问预算计算，达到可回收时间后仍可能命中暖缓存。

## 先分清是不是这一类

另一个应用成为前台，或者本窗口被最小化、被完全挡住，活动监视器里仍有一个网页内容进程和一个 GPU 辅助进程持续占 CPU。内存足迹很大，短时间采样里解压量也高，是同一类：进程还在碰已经压缩的堆。任务管理器显示页面状态和保留原因，未提供 PID。将系统采样归因到具体网址需要独立的进程对应证据。

WebKit 只在视图被隐藏、不在窗口里，或窗口被系统判定为完全挡住时，才停掉动画帧和合成。透明度和把视图挪到窗口外都不算。停在窗口里的预加载页，以及人已经切走、但窗口还在屏幕上的当前页，都会继续跑。

下面这些不是这一类，不要为此改页面活动：

- 切 Space、切标签、命令栏或侧栏本身慢。那是主线程和索引。
- 正在出声、正在采集摄像头、麦克风或屏幕，以及画中画。这些必须继续跑。
- 收藏格上盖着一整块预加载网页。那是视图还停在窗口原点，见 [启动后加载打了 Tag 的网站](../arc-replica-development/references/runtime-and-performance.md#启动后加载打了-tag-的网站)。
- 切到某一页后，下半截被空蒙层挡住，或停放页盖住当前页。见 [切页蒙层](../arc-tab-switch-mask/SKILL.md)。
- 切走标签过一会儿再选回来，页面重新加载。见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。

## 挂起与恢复期间的崩溃

1. 对照 `~/Library/Logs/DiagnosticReports/ArcReplica-*.ips` 与 `~/Library/Logs/Arc Replica/Crashes/crash-*.log` 的 PID、时间和可执行路径。用 `dwarfdump --uuid` 核对崩溃版本，再用该版本符号定位。应用的 `crash_handler` 会重新发出信号，从 `_sigtramp` 下方找原始调用。分享日志时隐去站点和个人信息。
2. 若主线程停在 `swift_task_isMainExecutorImpl`，上层可能是 `SystemSegmentedControl` 的弹窗测量，也可能是 WebKit 图层更新。查看 `HIE: M_` 线程名中的时间和 `SOME_OTHER_THREAD_SWALLOWED_AT_LEAST_ONE_EXCEPTION`，在该时间前后查同一进程的 AppKit 异常。HIE 只提示此前发生过异常。不要仅凭最终栈替换选择器，或凭另一进程的记录认定本次根因。
3. 用报告中的本地时间填写 `start` 和 `end`，保留异常后的多行栈。没有 HIE 时间时，从崩溃前数分钟向前查。关注 `The WKWebView is suspended`、`_pauseAllAnimationsWithCompletionHandler:` 和旧版 `applyHoldFallback`。区分已证实的异常、疑似同类崩溃和实际复现。若只在首次挂载时退出，另查[启动布局与执行器](../arc-replica-development/references/webkit-navigation.md#一打开就退出)。

```sh
/usr/bin/log show --style compact --start "$start" --end "$end" --info \
  --predicate 'process == "ArcReplica" AND (subsystem == "com.apple.AppKit" OR subsystem == "com.apple.hiservices" OR eventMessage CONTAINS[c] "WKWebView is suspended")'
```

### 挂起回调丢失或迟到

- [WebController](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 在 `prepareRest` 中已依次处理脚本、动画、媒体。WebKit 可在回调前就标记网页已挂起。`beginFreeze` 收到成功回调才从 `.freezing` 进入 `.frozen`。失败或未回调时保留保护，禁止超时后改回 `.live` 并重复暂停动画。保留准备阶段和恢复阶段各自的超时处理。
- 脚本或导航到达时，`performOnLivePage` 将操作放入 `resumeWaiters`。`beginThaw` 从 `.freezing` 和 `.frozen` 都可立即发起恢复，`.thawing` 期间合并请求。`activityGeneration` 使旧回调在恢复或更换视图后失效。`finishThaw` 只排空一次队列，再按最新活动策略决定是否重新休眠。
- 暂停和播放动画走 `ARWebSetAnimationsPaused`，媒体走 `ARWebSetMediaSuspended`。两者在 [ArcNativeBridge.m](../../source/Sources/ArcNativeBridge/ArcNativeBridge.m) 内直接调用 WebKit 并捕获同步异常。复用 [PageWebView.noteIfSuspended](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift) 通知控制器。动画调用未被接受时也要结束等待，媒体状态只在调用成功后更新。

## 只扩展这一处判断

新增一种「该不该停」时，只改 [PageActivityPolicy](../../source/Sources/ArcReplicaCore/Domain/PageActivityPolicy.swift)。`WebController.applyPageActivity` 已经按它决定隐藏、保持渲染和整页挂起。不要再写一套按前台应用名、域名或 PID 分支的定时器。

- **没有放进 `WebPageHost`、也不是当前窗格的视图**，能不能隐藏见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。用 `contentAlreadyShows` 核对选中标签和分屏组的所有窗格，宿主还没挂上时也算，这时同样不能藏，否则大文档会在画出之前被杀掉，界面只剩「网页进程已停止」。不要按网址或大小开例外。导航还没被接受时也不要藏，也不要挂起，否则这次加载会被丢掉。延后到解冻之后才执行的隐藏，要在执行时重新看页面是否已经放进宿主；沿用排队时的「不在屏幕上」会把刚切过来的页面藏住。
- **网页进程被杀掉时**，正在显示、应用在前台、窗口在屏幕上的这一页只自动重新打开一次，而且要等视图已经在宿主里并且没有被隐藏。用上次的请求重新 `load`，不要对已经死掉的进程调用 `reload`（那一次常常没有文档可刷新，按钮会看起来没反应）。普通停放页等到再次显示时恢复。「保持Active」和常驻网站允许在后台恢复。自动恢复仅重放 GET 或 HEAD。自动重放完成时只清除 `automaticReplayInFlight`，跳过历史记录并保留 `webProcessRecovered`，同一次打开里再次退出就显示「网页进程已停止」。用户再点「重新载入」用同一次请求再开，仍然只自动续一次。进程已经没了，不要再等挂起回调。
- **离开页面后的三段**见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。活动窗口内不要挂起，也不要跑脚本。窗口过了才先跑 [PageRenderingHold](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageRenderingHold.swift)，等脚本回调后再 `_pauseAllAnimations`，然后 `_suspendPage:`。不要把这三步并行。到了这一页自己的隐藏窗口才隐藏。内存警告、严重发热和 critical 会缩短窗口，压力过去再按时钟恢复。系统没有挂起方法时，中间这一段只保留脚本和暂停动画。观察新框架时只看这次新增的节点，不要在每次变动时 `querySelectorAll` 整篇文档。
- 切回来先恢复进程，再取消保持。被挡住期间排上的动画帧要补一次，避免动画循环断掉。
- 脚本、查找、导航和快照必须走已有的 `whenLive` 或 `waitUntilLive()`。挂起后 WebKit 对加载、刷新、前进后退、停止、`evaluateJavaScript` 和 `callAsyncJavaScript` 抛的是 `NSException`，原因是 `The WKWebView is suspended`。`try?` 接不住，进程 `SIGABRT`，文本日志是 `C++ exception handling detected but the Swift runtime was compiled with exceptions disabled`。如果只看到稍后发生的执行器崩溃，按上面的时间线查证。
- `callAsyncJavaScript` 写在 Swift 扩展里，不能覆盖。新的脚本调用走 [invokeWebScript](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)。异常要在 [ArcNativeBridge](../../source/Sources/ArcNativeBridge/ArcNativeBridge.m) 的 `@try` 里接住，而且 `@try` 和 WebKit 调用之间不能再有 Swift 帧：Swift 帧会把 `NSException` 变成进程中止，`CrashLog.catching` 包不住。通过 `noteIfSuspended` 识别挂起异常并调用 `noteSuspended`，把状态改回已挂起并再恢复一次。加载、刷新、前进后退、停止和 `evaluateJavaScript` 已在 `PageWebView` 里走同一组 ObjC 包装；这些包装必须调用 `WKWebView` 自己的实现，不能再发回子类，否则会递归到栈溢出。不要在每个调用点再写一份 `@try`，也不要按网址开例外。
- `_suspendPage:` / `_resumePage:` 的完成回调可能在函数返回之后才执行。[invokeFreeze](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 传给 WebKit 的 block 必须是 `@escaping @convention(block)`。标成不可逃逸时，集成检查或离开前台后会在 `beginFreeze` `SIGTRAP`，消息是 `closure argument passed as @noescape to Objective-C has escaped`。不要改成同步空回调来躲开。[PageRenderingHold.setAnimationsPaused](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageRenderingHold.swift) 传给暂停或恢复动画的 block 同样必须可逃逸。在 `createWebViewWith` 里换页时，调试构建会在 `setAnimationsPaused` 上以同一消息 `SIGTRAP`。不要为此去掉这次暂停。
- `await web.callAsyncJavaScript` 和 `await web.evaluateJavaScript` 与完成回调是同一个 Objective-C 选择子，子类盖不住。要等动画帧或读页面结果时走 [invokeWebScript](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)，并先 `waitUntilLive()`。成功要有和失败不同的返回值，例如两帧画完后 `return true`。立即得到 `nil` 只说明这次调用没有跑完，不是页面已经画好。调用边界上的超时只用来避免永等，不能代替解冻后再画。侧栏菜单打进网页视图而停住时，按 [Agent 验收](../arc-agent-checks/SKILL.md) 改查找，不要在这里按标签名列例外。
- 隐藏或停在窗口外的页面不要做边距修正。那一次修正会把已经压缩的网页内存再解压回来。

正在出声、采集和画中画保持原样，包括没有放进页面宿主的那些。不要为了省 CPU 把它们隐藏或挂起。

## 内存只收暖缓存

暖缓存预算由 `PageActivityPolicy.warmLimit` 控制，正常为 10，压力升高为 3，严重压力或离开前台满 20 秒为 0。`retainedTabIDs` 保留正在显示的窗格、开启「保持Active」的标签和命中常驻网站规则的页面。还没到这一页自己的隐藏窗口的页面也留下，过了才丢掉，见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。`keepsRunningWhenIdle` 再留下仍在出声、采集或画中画的控制器。这只释放暖缓存里的网页进程，不改变标签本身，也不要另做一套淘汰。

按 `max(0, warmLimit - keep.count)` 计算还能补入多少过期页。例如正常预算为 10，已保留 8 页时最多再补 2 页。预算为 0 时仍保留受保护的页面。

## 检查

构建前依当前项目约束预检，复用登记的缓存。按需从项目根目录执行以下入口，已有匹配的发布包时直接运行无头检查。

```sh
/usr/bin/arch -arm64 make core-checks
/usr/bin/arch -arm64 make build
ARC_REPLICA_UI_REPORT_DIR=source/.build /usr/bin/arch -arm64 python3 tools/validate_runtime.py --page-activity
```

`--page-activity` 复用 [RuntimeUIRunner](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)、临时会话、非持久化 WebKit 和本机回环页。检查压力暂停与恢复、三页并发、已关闭固定项、历史和访问时间、定时休眠回收、首次恢复与再次停止，以及任务管理器的命令派发和隐藏布局。核对 `source/.build/page-activity-checks.json` 的 `failed == 0`、`executable_path` 和 `executable_sha256`。缺报告先看同目录的 `page-activity-checks.log`。无头检查覆盖命令和布局，前台点击、真实负载采样及安装副本需各自的验证依据。

修复挂起竞态时核对 `checkSuspendedPage` 的具体断言。它在回环页等到“已挂起”，确认动画暂停与播放、媒体挂起与恢复均能安全返回挂起错误，再检查两个等待操作和原页面脚本。此用例没有强制造成挂起回调丢失或迟到。若改动涉及该时序，单独说明是否复现，不能用通过次数推断长期稳定性。安装后按[安装版无头验收](../arc-replica-development/references/source-installation.md#安装版无头验收)在正式路径复测。

策略用例是 `checkPageActivityPolicy`，连同暖缓存预算为 0 时保留可见窗格和「保持Active」页、回收仅有 Tag 的过期页的断言，都在 [PresentationChecks.swift](../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift)。访问排序和回收的计时方法见[大工作区性能对照](../arc-replica-development/references/runtime-and-performance.md#大工作区性能对照)。

修改脚本入口或挂起回调时，还要关注导航、自动填写和 Boost 的回归。完整窗口验收见 [Agent 验收](../arc-agent-checks/SKILL.md)，仅在用户允许可见调试时运行。

## 怎样才算做完

模型断言通过、提交说明写了挂起，或工作区里已经有对应改动，都不是运行结果。问「彻底完成了吗」时分开写这三层，缺哪层就说哪层没做：

- **源码。** `PageActivityPolicy`、渲染保持、整页挂起和暖缓存回收都在当前工作树里，而且没有把未提交的调用改动说成已经提交。
- **正在运行的进程。** 按 [源码安装](../arc-replica-development/references/source-installation.md) 核对实际可执行文件的路径和 SHA-256。活动监视器里的旧 PID 仍是替换前的进程时，CPU 和内存都还是旧的。
- **同一条件下再采样。** 另一个应用在前台时，网页内容进程和 GPU 辅助进程不再持续占住采样里的那一档 CPU；短时间解压量不再因为这些页面反复碰已压缩的堆而居前。暖缓存释放后，足迹里多出来的那一部分应下去。核对仍占用内存的页面时，检查最近访问时间、「保持Active」和常驻网站规则。

正在出声、采集或画中画的页面继续占 CPU 是预期，不要为了让采样变低把它们挂起。
