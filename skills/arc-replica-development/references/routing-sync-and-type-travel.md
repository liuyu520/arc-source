# 复刻版链接路由、云同步与 Type Travel

这三项都在复刻版自己的会话里。原版 Arc 的外链去重和搜索框回车仍走辅助应用，见 [原版链接路由](original-arc-link-routing.md) 与 [原版搜索框去重](original-arc-command-bar.md)。不要把两边的完成条件混报。

## 链接路由

外链默认开关、⌥⌘ 点击与小窗内新标签的分发见 [Little Arc 打开入口](../../arc-little-arc/SKILL.md#从打开入口追到标签)。

复用 [BrowserState.routingRules](../../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) 和 [RoutingRule](../../../source/Sources/ArcReplicaCore/Domain/BrowserModels.swift)。不要另建一套规则表。

- `BrowserStore.open` 默认 `route: true`。地址栏替换当前页（`replace: true`）不改 Space，也不把当前页送进 Little Arc。
- 最长主机后缀胜出。`opensInLittleArc == true` 时走 `openInLittleArc`，不新建侧栏标签。该字段可选，旧会话没有它仍能解码。
- 命令栏首项和实际打开共用 `BrowserStore.openPlan`。计划先定目标 Space 或 Little Arc，再决定能否复用标签。规则明确指定 Space 时，只匹配在该 Space 可见的标签。快速输入后回车的验证见[运行时与性能](runtime-and-performance.md#复刻版再次打开网址时定位已有标签)。
- 导入的 Arc 默认目的地只留在外链入口。命令栏不要因为原版默认是 Little Arc，就把每次输入都送出去。
- 设置里添加规则：当前 Space，或勾选后在 Little Arc 打开。删除 Space 时沿用现有清理，不要留下指向已删 Space 的规则。

## 云同步

复用 [CloudSessionSync.swift](../../../source/Sources/ArcReplicaCore/Sync/CloudSessionSync.swift)。同步的是会话快照，不是密码库，也不是原版 Arc 目录。

- 本机 ad-hoc 签名没有 iCloud 容器。设置里选择一个文件夹即可，iCloud 云盘中的文件夹也算。有开发者签名且容器可用时，才使用 `ubiquityDirectory()`。不要为了文件夹同步往基础 entitlements 里加 iCloud 能力，以免 ad-hoc 安装失败。
- 目录里写 `session.sync.json`。游标在 Application Support 的 `cloud-sync-cursor.json`，不放进会同步的会话，避免回声把修订号打高。
- 只有开启同步的本地修改才递增 `CloudSyncBookmark.revision`。采用云端时保留本机 `deviceID`，并用 `applyingCloud` 避免再递增。
- 两边都比游标新，且远端不是本机回声时，保留本机并露出冲突。不要静默覆盖。关闭同步要再推一次，让其他端看到 `enabled == false`。
- 测试会话和 `ARC_REPLICA_STATE` 指向的文件不要调用 `resumeCloudSync()`，避免接到用户的同步文件夹。

## Type Travel

复用 [TypeTravel.swift](../../../source/Sources/ArcReplicaCore/Navigation/TypeTravel.swift)。这是侧栏键盘目标下的直接跳转，不是再开一个命令栏。

- 只有侧栏自己拿着键盘，或查询尚未清空时，才吞字母。命令栏、查找栏、资料库、Peek、二维码、图标选择和系统弹窗打开时把按键交回去。
- 网页输入框的第一响应者经常是 `WKContentView`，不是 `WKWebView`，类名里也不含 `WKWeb`。响应者在网页里，或是可编辑的原生文本框时，按键必须交回，并取消侧栏键盘目标和未完成的查询。否则点过一次侧栏之后，查询会不断续命，网页里的字就进了左下角胶囊。
- 点在网页或文本框上时立刻交还键盘，不要等 WebKit 从网页进程回来再改第一响应者。选中页面并且焦点确实落在网页上时也要交还。
- 匹配当前 Space 的标签和文件夹，以及其他 Space 的标题。标题前缀优先于包含，当前 Space 优先于其他 Space。
- 回车才执行：标签用 `select`，Space 用 `switchSpace`，文件夹只展开。方向键只改高亮。约 1.4 秒无输入后清空查询。
- `AppDelegate` 安装应用内本地监视器，退出时移除。保存组合键先走[侧栏快捷键分发](../../arc-sidebar-keys/SKILL.md#切换侧栏的快捷键)。其余按键仅在主工作区窗口交给扩展和 Type Travel。

### 网页键盘被侧栏抢走

左下角胶囊由 `SidebarView.typeTravelCapsule` 显示查询结果。「没有匹配」表示当前查询没有命中。网页里输入的字出现在胶囊时，检查 `AppDelegate.routeBrowserInput` 交给 `consumeTypeTravel` 的按键及当时的第一响应者。[胶囊视图](../../../source/Sources/ArcReplicaKit/Features/Sidebar/SidebarView.swift) · [输入分发](../../../source/Sources/ArcReplicaKit/Application/AppDelegate+Commands.swift)

沿用下面的入口，不要再装一套监听，也不要在左下角放真正的文本框：

- 谁占着键盘： [KeyboardFocus.swift](../../../source/Sources/ArcReplicaKit/Features/Workspace/KeyboardFocus.swift) 的 `pageOrField`、`nativeField`、`clickTargetsPageOrField`。
- 吞键和交还： [BrowserStore.swift](../../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 的 `consumeTypeTravel`、`releaseSidebarTyping`。侧栏点击仍只把 `sidebarKeyboard` 设为真；页面或文本框拿到焦点时清掉它和未完成的查询。`focusSelectedPage` 只有在焦点确实落到网页上时才交还。
- Type Travel 只处理 `event.window` 为主工作区窗口的按键和点击。点在网页或文本框上就交还，不要等网页进程回写第一响应者。
- 扩展快捷键仍走 [WebExtensionHost.swift](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebExtensionHost.swift) 的 `performShortcut`，用 `nativeField` 避开原生文本框。不要因此关掉网页里的扩展快捷键。
- 匹配算法仍在 Core 的 `TypeTravel`。排序和这里的键盘归属是两件事。

同类判断都走 `KeyboardFocus`，不要各自写类名包含 `WKWeb` 或只看 `is NSTextView`。网页字段聚焦时第一响应者经常是 `WKContentView`；原生文本框在字段编辑器挂上之前是可编辑的 `NSTextField`。这两种都算已经占着键盘。

## 检查

`make core-checks` 覆盖旧规则解码、Little Arc 规则、云端往返、回声、单边采用、冲突和 Type Travel 排序。它不证明网页输入没有被侧栏抢走。改这些文件后跑它即可。技能或说明改动不需要个人 Profile、钥匙串或真实 iCloud 登录。文件夹同步是否跨设备可见，要等用户选定目录后再看，不能用临时目录代替。
