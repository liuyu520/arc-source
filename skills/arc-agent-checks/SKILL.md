---
name: arc-agent-checks
description: 在 arc-replica 为 AI Agent 添加、收窄或排查自动化验收时使用。涵盖检查记录的期望值与实际值、稳定 accessibility identifier、source/Fixtures 页面与 Cookie 响应、工作区场景目录、失败探针、下载确认框必须等 sheet 消失，以及页面菜单芯片行必须点视图本身。也用于窗口或下载套件超时后没有正常退出、侧栏复制链接或加 Tag 时主线程停在事件循环、辅助功能查找钻进网页、侧栏的行时灵时不灵地点不到、应用模态的提示框把检查卡住、要量图标落在哪一列或行底有没有变色时使用。不要另起 XCTest 或第二套界面运行器。
---

# Agent 验收

项目根目录是本文件所在目录的 `../..`。命令在项目根目录执行。套件选哪一条，见 [核心 UI 自动化回归](../arc-replica-development/references/analysis-and-delivery.md#核心-ui-自动化回归)。本文件只规定 Agent 如何扩展和阅读这些检查。

不另起 XCTest、第二套进程或第二份报告格式。领域规则进 `ArcCoreChecks`；界面场景只断言窗口上必须看见的东西。夹具只用合成数据或临时会话，不写真实 URL、标题、Cookie、密码或网站存储正文。不为了好测去改登录、钥匙串或自动回填。

## 先读失败现场

报告里每条检查至少有 `name` 和 `passed`。失败时可以多三个字段，空字段不出现：`expected`、`observed`、`error`。工作区 `require` 失败时，检查名就是那句断言，不再包一层 “Integration exception”。其它抛出的错误仍记为 “Integration exception”，句子在 `error`。

同一份报告若含 `probe`，旁边还有同名的 `*.probe.json`。先看这两个，再打开 Runner。探针只在有失败时写。顶层字段是 `keyWindow`、`firstResponder`、`fieldEditor`、`palette`、`sheet`、`message`；有选中标签时有 `selected`（`id`、`url`、`title`），有页面时有 `page`（`url`、`title`、`loading`、`activeElement`）。`controls` 和 `sheetControls` 只收有 identifier 的节点，以及按钮、文本框和弹出按钮。`fieldEditor` 为真表示焦点在字段编辑器，不是网页。

调试构建跑出的 `analysis/*.json` 只对应该次可执行文件的 SHA。不要用它覆盖以前发布构建留下的验收记录，除非这次任务就是刷新证据。

这些套件运行的是 `source/.build` 里已有的应用，不会自己构建。改了应用源码之后，先在项目根目录运行 `python3 source/scripts/build_app.py --debug`。源码变了而报告里的 `executable_sha256` 没变，就是在检查旧程序。校验跑着的时候不要改源码：验证器会判「可执行文件在校验期间变了」，直接判失败并删掉这一轮的报告。

工作区打开搜索结果超时时，先核对 `probe.selected` 与 `probe.page` 的网址、页面标题和 `loading`。地址和标题正确但仍在加载，只能说明超时时已导航到目标。复跑时给 `ARC_REPLICA_UI_REPORT_DIR` 指定新目录，保留首轮 JSON、探针与日志，再用同一可执行文件跑完整 browse 和 reopen，分别记录两次结果。涉及命令栏焦点时，已有 command-bar 场景覆盖打开搜索后按 ⌘L 切到当前地址，再按 ⌘T 回到空搜索框。[工作区检查](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift)

## 夹具目录

页面和静态响应放在 `source/Fixtures/`，不要再复制一个 `BaseHTTPRequestHandler`。

| 路径 | 契约 |
| --- | --- |
| `webkit/page.html` | 占位符 `{{TITLE}}`、`{{FIXTURE}}`、`{{USER_AGENT}}`、`{{ICONS}}`、`{{KEY_PROBE}}`、`{{LOGIN}}`、`{{NOTE_ATTRS}}`。`data-fixture` 为 `one` 或 `two`。查找仍依赖正文里的 “Arc integration fixture”。 |
| `webkit/tone.wav` | 以 `RIFF` 开头的静音 WAV。静音和播放指示必须用这个真实媒体，不要改成测试专用 API。 |
| `webkit/download-links.html` | `{{PORT}}` 换成回环端口。 |
| `cookie/responses.json` | 路径到 `body` 和 `cookies`。`{{TOKEN}}` 由服务器替换。慢响应、按 Cookie 分支和重定向仍在 `tools/validate_cookie_lifetime.py`。 |
| `scenarios/workspace.json` | 场景名和前置关系。它是目录，不是逐步解释器；只改这个文件不会多跑一步。 |

扩展和原生夹具还没有并进这个目录。WebKit 主页面由 `tools/validate.py` 读文件；下载页由 `tools/validate_downloads.py` 读文件。

## 稳定 identifier

人看的标签留着。检查用 [InterfaceID](../../source/Sources/ArcReplicaKit/UI/InterfaceID.swift)：

| 控件 | identifier |
| --- | --- |
| 工具栏命令 | `command.<BrowserCommandID>` |
| 侧栏标签和收藏 | `sidebar.tab.<uuid>` |
| 侧栏 Tag 胶囊 | `sidebar.tag.<uuid>` |
| 侧栏「已标记 N」开关 | `sidebar.filter.tagged` |
| 侧栏共用的一块选中底 | `sidebar.selection` |
| 设置表单底部的「撤销」提示 | `settings.undo` |
| 设置里「标记的页面启动时自动载入」「打了标记的标签悬浮时自动切换」「新建的文件夹默认折叠」 | `settings.taggedLaunchLoad`、`settings.taggedHoverSwitch`、`settings.newFolderCollapsed` |
| 设置里链接分流规则的域名输入框 | `routing-rule-host` |
| 侧栏滚动 | `sidebar.scroll` |
| 侧栏宽度分隔条 | `sidebar.resize` |
| 更改图标面板的色值输入框、颜色井、色块 | `sidebar.icon.input`、`sidebar.icon.colorWell`、`sidebar.icon.swatch.<HEX>`（色块换成圆形后标识不变，用读屏标签区分） |
| 多分屏分隔条 | `split.divider.<group-uuid>.<index>` |
| 页面菜单 | `toolbar.pageMenu` |
| 此页历史菜单项 | `page-history.<back\|current\|forward>.<steps>` |
| 设置目录的搜索框、表单 | `settings.search`、`settings.form` |
| 设置目录的一章、这一章的标题行 | `settings.category.<SettingsCategory>`、`settings.heading.<SettingsCategory>` |

`RuntimeUIRunner.control` 先按 identifier 找，找不到再用标题、标签或值。侧栏滚动先认 `sidebar.scroll`，且溢出仍须大于 80；认不到才用左边几何判断。新按钮两样都加，不要只留中文标题。

页面菜单芯片行的点击验收见[功能行与普通行](../arc-replica-development/references/runtime-and-performance.md#功能行与普通行)。沿用那里指定的点击，不要另写点击器。

## 侧栏菜单和查找

有 `sidebar.tab.<uuid>` 时，从这一行的视图往上要菜单，不要用屏幕坐标 `hitTest` 再调用 `menu(for:)`。坐标打进 `WKWebView` 或其子视图时，`menu(for:)` 会同步询问网页进程；页面已挂起时主线程停在最外层 `nextEvent` / `mach_msg`，外层 `waitFor` 的时限走不到。`RuntimeUIRunner.sidebarMenu` 已按标识查找，并在走进网页视图前停下。标题回退也不得向网页视图要菜单。

`find` 不进入 `WKWebView` 或 `AXWebArea`，并用已访问集合挡住控件图成环。新的查找沿用这一处，不要再从窗口根做无界递归。

`find` 和 `control` 都要角色。合并过的标题这类角色由 SwiftUI 决定的元素，用 `RuntimeUIRunner.identified(_:in:)` 只按 identifier 找。纯图片的 `NSButton` 暴露给辅助功能的是它的 cell：identifier 和标题要设在 cell 上，视图上重写的 `accessibilityPerformPress` 也不会被走到。工具栏的后退、前进、重新载入和页面菜单已按此处理，原因和做法见 [界面绘制](../arc-ui-paint/SKILL.md)。

`accessibilityFrame` 是 AppKit 的屏幕坐标。判断一个元素在不在窗口里，把 `contentLayoutRect` 加上窗口 `frame` 的原点作为可视区域，只加这一次；多加一次窗口位置，所有元素都会被判成不在屏幕内。

## 行要点得到，先等它稳定

状态一变，列表会重挂可见的行，行的辅助功能元素要下一轮才回来。断言之前先等下一步要用的东西：`IntegrationRunner.waitFor { hittable(title, in: window) }`、等菜单里出现那一项，或者等控件的值变成目标值。状态刚变就断言，同一份代码会时灵时不灵。

开着系统「键盘导航」的 Mac 上，SwiftUI 给每个按钮盖一层自己的焦点环视图，`accessibilityHitTest` 从此停在整行的容器上：返回一个没有标签的组，按钮是它的子元素。`hittableButtonPoint` 认这种情况，命中的元素里找得到这个按钮就算点到。未改动的构建上也是这样，不是侧栏改动带来的。不要为此放宽别的查找；「点不到」时先用 `control` 看元素在不在，再决定是界面没画出来还是没等到。

侧栏的列表有行动画，单元格换内容也是异步的。断言行还在不在、在哪，要等动画过去（一次开合约 0.2 秒）。应用这边不要在更新里用 `table.layoutSubtreeIfNeeded()` 提前出单元格来迁就检查：那样出来的行内容还没排好，合成点击会落空，曾经让三项关闭固定标签的检查时灵时不灵。

## 往窗口里投按键

按键经 `NSApp.postEvent` 投进窗口，窗口号要写对，侧栏的监听器才收得到。刚选中的页面要等挂载结束才拿走键盘；测侧栏自己的按键时先等一下，再 `window.makeFirstResponder(nil)`。`performCommandKey` 走的是菜单的等效键，不经过这条路径。

## 设置表单里的控件怎么找

- 分组表单（`.grouped` 的 `Form`）里的开关和带标题的输入框，不一定把文字暴露成标签。按标题在整棵辅助功能树里找「标记的页面启动时自动载入」，一个元素都没有；按 identifier 才找得到。所以这两类控件一定要有 identifier，检查用 `identified(_:in:)` 取，再用 `accessibilityPerformPress` 拨动开关。按钮和弹出菜单照旧按标题找。
- SwiftUI 的 `accessibilityHint` 读回来是 `accessibilityHelp`。它的节点是 `AccessibilityNode`，转不成 `NSAccessibilityProtocol`，转过去只会得到空。照 `checkSettingsFeedback` 里 `hint(_:)` 的写法：把 `accessibilityHelp` 当可选方法存下来再调用。
- 给设置加一节之后，把名称加进该章节的 `keywords`，否则目录搜索搜不到它。

## 应用模态的提示框

`prompt` 和删除确认用的是 `NSAlert.runModal`。等动作返回再去找按钮，会卡死在模态循环里。动作之前先用 `answerNextAlert` 上好定时器：它挂在 `.common`、`.modalPanel`、`.eventTracking` 三种模式上，往可编辑的输入框里写字，把提示框里的每一行读出来，再按下指定的按钮。用完让定时器失效。

## 量位置和底色

- `redIconStart` 读一条穿过行中线、一个点高的像素带，返回第一列红色的位置。给几行各设一张半红半透明的自定义图标，就能比较不同嵌套层级的图标是不是落在同一处。
- `rowFill` 读的是网址样式检查取色的那一点，比较前后两次的值可以判断有没有叠一层底色。
- 检查工具做不了真实的鼠标拖动。拖放的视觉反馈只能请用户拖一次，不要用模拟的按下和松开冒充。

## 套件停住

每条 `check` 之后就把当前断言写入输出文件，不等整套结束。进程被超时停掉时，[validation.py](../../tools/arcdev/validation.py) 若已经读到这份 JSON，就保留已跑过的断言，并补一条失败：`The app check finished before the process was stopped`。先看这条之前的最后一项，下一句调用才是卡住的地方。不要把套件超时加长来掩盖一次不返回的调用，也不要留下只用于定位的 `RUNTIME` 进度行。

主线程采样若整段都在最外层事件循环，等待的是没有轮询的续体。脚本、动画帧和快照的规则见[离开前台后的网页与 GPU](../arc-background-activity/SKILL.md)。下载交接和 `window.open` 见[网页链接与附件下载](../arc-replica-development/references/webkit-navigation.md#网页链接与附件下载)。

关闭系统确认框用 `dismissSheet`。按钮动作后仍可能返回 `false`。必须等到 `attachedSheet == nil` 且调用方给出的消息条件成立，再点下一个链接。崩溃栈同时出现 `NSSheetMoveHelper` 时，仍按 [下载提示框的关闭验证](../arc-replica-development/references/analysis-and-delivery.md#下载提示框的关闭验证) 查是谁提前清了 `store.message`。

## 工作区场景

名字和顺序以 `source/Fixtures/scenarios/workspace.json` 为准，并与 `IntegrationRunner+Workspace.swift` 里的 `browseScenarios` 一致。`tools/validate.py` 发现两边不一致会直接退出。

- 不带 `--scenario`：browse 全部跑完，再在第二个进程里 reopen。两段共用临时会话。
- `--scenario` 只能是目录里的名字，且必须和 `--workspace` 一起用。browse 场景会先跑它之前的每一步，因为后面的步骤依赖前面的会话。
- `reopen` 会先无过滤地跑完 browse，再只跑 reopen。不要把半截 browse 的会话交给重开。

```sh
python3 tools/validate.py --workspace --scenario command-bar
python3 tools/validate.py --workspace
```

页面是否显示，沿用 `showing`：选中标签、挂载窗口、可见、URL 和标题。测刷新时先改当前文档标题，再按 ⌘R，确认原标题回来且标签 ID 不变。

`reload-and-find` 还会让网页取回焦点，再按 ⌘F，确认查找栏保留原词且字段编辑器重新接收输入。无头复现方法和单独验证 180 秒闲置关闭的步骤见[页内查找验收](../arc-find-in-page/SKILL.md#怎么验)。

加一步时放进已有场景函数。这一步会弄脏后续断言所依赖的会话时，再加一个场景：同时改 Swift 数组和 JSON 目录，保持相同顺序。不要把按键步骤写成 JSON 就指望运行器执行。

## 改完怎么验

只改技能或文档时，核对 frontmatter、路径和命令，不启动浏览器，也不碰钥匙串。改了 Runner、identifier 或夹具时，用已经构建的应用跑对应的一条命令；应用源码也有改动，就先运行 `python3 source/scripts/build_app.py --debug`。改了领域检查时跑 `make core-checks`。通过数从当次报告读取，不写进技能。
