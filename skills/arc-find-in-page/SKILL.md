---
name: arc-find-in-page
description: >
  在 arc-replica 维护右上角「在页面中查找」搜索框。适用于 ⌘F 重聚焦与选区搜索、输入法组词、
  查找栏三分钟闲置关闭、⌘G 双向跳转、⌥Esc 恢复阅读位置、匹配计数、高亮、上下文预览、
  正则查找和 ⇧⌘F 跨标签页搜索，以及无头回归。地址栏、命令栏和侧栏打字搜索另有入口。
---

# Arc 页内查找

用户说「右上角搜索框」时，按占位文字「在页面中查找」、上下箭头和关闭按钮确认组件。项目根目录是本文件所在目录的 `../..`。

## 从命令定位到页面

- ⌘F、⌘G、⇧⌘G、⇧⌘F 分别走 `.find`、`.findNext`、`.findPrevious`、`.findInSpace`。复用浏览菜单、工具栏和用户改键的分发逻辑。查找栏显示时，`consumeTypeTravel` 会把按键让给输入框。[命令定义](../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) · [页面菜单](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) · [键盘路由](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)
- `BrowserPane` 通过 `FindPaneBounds` 提供窗格边界。`WorkspaceView` 按选中标签解析边界，再把 WebKit 返回的相对坐标换算到工作区。检查避让时覆盖左右和上下分屏、缩放、预览展开与窄窗口。右上角遮住匹配时靠左，两侧都遮住时靠下。页边标记的 Canvas 透传点击。查找栏和登录候选共用 `ReplicaTheme.pageTopFloatInset`。[窗格](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) · [工作区](../../source/Sources/ArcReplicaKit/Features/Workspace/WorkspaceView.swift) · [查找栏](../../source/Sources/ArcReplicaKit/Features/Browser/FindBar.swift)
- `PageFind` 负责当前查找、异步任务和焦点请求。`BrowserSession.findMemory` 在对应标签的会话里记住查询、搜索方式和位置。切换标签时收起，关闭后 ⌘G 仍可前进，⇧⌘G 后退。主文档导航让旧匹配位置失效。浏览器磁盘会话里无需保存搜索词或网页摘录。[查找状态](../../source/Sources/ArcReplicaKit/State/PageFind.swift) · [页面会话](../../source/Sources/ArcReplicaKit/Engine/BrowserSession.swift)

## 输入和焦点

1. 首次和重复 ⌘F 都调用 `PageFind.focus()`。即使 `showFind` 连续为真，`focusRequest` 仍递增。查找栏可见但打不进字时，检查 `window.firstResponder` 和 `page-find-query` 的 `currentEditor()`。主队列下一轮再检查窗口、请求和显示状态，聚焦实际的字段编辑器并全选原词。
2. 用网页选区启动时先按原文搜索。选区为空沿用原词，用户手动编辑后恢复普通语法。异步选区返回前用户已经输入、切页或关闭时，丢弃旧结果。
3. `FindField` 借助 `NSTextView.hasMarkedText()` 在组词时取消待处理查询，提交后防抖 150 ms。回车和箭头共用 `move(backward:)`，待执行的输入查询要取消，避免重复跳转。连续按键按请求位置累计，匹配序号从 1 开始。

## 匹配、高亮和阅读位置

- [WebKit 查找](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+Find.swift) 通过 `invokeWebScript` 把参数送入 `.defaultClient`。用 TreeWalker 按块收集文本，支持跨行内元素匹配。复用 Range 驱动高亮、序号、滚动及预览，DOM 变化时使索引失效。只移除本功能注册的两种高亮，保留页面选区和其他高亮。PDF 和缺少自定义高亮支持的环境走 [原生查找](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift)，其布尔回调只能报告有无匹配。
- 空格分词按同段匹配，竖线表示任选，双引号匹配短语，斜杠包围的正则在限时 Worker 中执行。「按原文查找」可搜含这些字符的日志。预览每组 50 条。翻组只换摘要，点击行再按绝对序号跳转。
- 长日志用分块的 UTF-16 偏移记录全部命中。滚动条最多采样 200 处，按视口位置绘制附近最多 120 个结果，当前项单独强调。遇到 WebKit 的 `Document::updateHighlightPositions` 占满 CPU 时检查在用的高亮数量。绘制预算只影响同时显示的范围，计数和跳转要能越过第 5,000 条。
- 动态网页通过隔离世界的 `MutationObserver` 合并变动。收到 `arcFindChanged` 时核对页面和请求 ID，再按原 Range 锚点更新计数和预览。被动刷新保留滚动位置和闲置截止时间。结束查找时移除观察器、动画帧、定时器和本次高亮。
- 首次跳转前记录页面和滚动容器的位置，重复查找保留起点。Esc、关闭按钮和超时停在当前阅读位置。⌥Esc 恢复起点。按键分发要给输入法候选、命令栏和模态窗口留出处理机会。[事件分发](../../source/Sources/ArcReplicaKit/Application/AppDelegate+Commands.swift)
- ⇧⌘F 只遍历当前 Space 可见、同 Profile 且已加载可运行的会话。用 `store.controllers` 读取，`controller(_:)` 会创建并载入页面。统计时只累计数量。上下方向键循环选择结果，按标签 ID 保持选中行。回车和点击共用 `select(_:)`，重新核对标签、会话和导航代次，再走 `store.select`。

## 从最后一次查找操作计时

编辑、点击输入框、切换结果和再次查找都调用 `noteActivity()`。网页滚动可收起查找栏，保留截止时间。展开后重新聚焦并续期。`PageFind.idleTimeout` 使用单调时钟等待 180 秒。任务由查找会话持有，视图重挂载也沿用原截止时间。取消后仍核对取消状态和时间戳，防止旧任务误关新一轮查找。[网页滚动](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)

## 怎么验

- 使用当前源码构建的调试应用，在项目根目录运行 `python3 tools/validate_runtime.py --page-find`。该入口使用临时会话、禁用外部导航、非持久 WebKit 数据和隐藏窗口。检查真实输入框、菜单快捷键、组词、CSS 高亮、阅读位置、跨页计数和跳转。[无头场景](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+PageFind.swift) · [启动限制](../../source/Sources/ArcReplicaKit/Application/ArcReplicaApplication.swift)
- `python3 tools/validate_runtime.py --page-find-idle` 在上述检查后实等三分钟，核对中途编辑能跨过原截止点，末次操作满 180 秒才关闭。长文档场景用 5,203 行日志检查末尾跳转、滚动位置、追加和删除内容、在文首插入匹配及网站自身高亮的保留。[长文档和超时检查](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+LongPageFind.swift)
- 用户明确要求可见调试时，`python3 tools/validate.py --workspace --scenario reload-and-find` 会先跑 `command-bar`，再检查刷新、网页取回焦点、重复 ⌘F 和关闭。[工作区回归](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner+Workspace.swift) · [验收说明](../arc-agent-checks/SKILL.md#工作区场景)
