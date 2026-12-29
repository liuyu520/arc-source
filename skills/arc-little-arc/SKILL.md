---
name: arc-little-arc
description: >
  在 arc-replica 开发和排查 Little Arc 小窗。适用于多个网页弹出多扇窗口、水平 Tab 切换丢状态、
  标签溢出、外部链接和 ⌥⌘ 点击分流、全局快捷键、移入 Space、逐页归档及无头验收。
  主窗口侧栏和原版 Arc 的外链去重辅助应用另有入口。
---

# Little Arc 小窗与水平标签

项目根目录是本目录的 `../..`。先分清问题出在链接去向、小窗的标签选择，还是 WebKit 页面的挂载。用一个普通窗口连续打开两个不同网址，记录窗口、选中标签和主工作区选中项，能区分这三类问题。

## 从打开入口追到标签

- 外部 HTTP(S) 链接经 [AppDelegate](../../source/Sources/ArcReplicaKit/Application/AppDelegate.swift) 进入 `store.open(..., external: true)`。冷启动时先暂存，等小窗回调和工作区就绪再分发。复用 [BrowserState.openPlan](../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift) 和 [externalDestination](../../source/Sources/ArcReplicaCore/Import/Arc/ArcConfiguration.swift)。先匹配本地最长域名后缀，再匹配导入的具体规则，最后才用外链默认去向。命令栏普通输入不套用外链默认值。命中小窗时保留主窗口选中页。
- 「设置 → 链接分流」的 [LittleArcSettings](../../source/Sources/ArcReplicaKit/Features/Settings/LittleArcSettings.swift) 绑定全局快捷键、修饰键点击、外链默认去向和闲置归档。四个本地覆盖值为 `nil` 时继承原版，撤销要恢复原可选值。无导入配置时前两项开启，外链默认进入主窗口，归档默认 6 小时。重新导入时核对 [ArcConfigurationPolicy](../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift) 保留本地覆盖。
- [LittleArcHotKey](../../source/Sources/ArcReplicaKit/Application/LittleArcHotKey.swift) 用 Carbon 注册当前有效快捷键，默认 ⌥⌘N。检查改键、取消绑定、冲突提示及注销。关闭全局注册仍保留应用内命令。排查外链时先确认 macOS 是否把 URL 交给了复刻版，无需改系统默认浏览器。
- [WebController](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 的 `openLittleArcLink` 同时覆盖导航策略和新窗口回调。显式 ⌥⌘ 点击优先于自动 Peek，小窗内普通 ⌘ 点击也能新建标签。一次操作只消费一次，保留下载、私密浏览和非 GET 请求的边界。`target="_blank"`、`window.open` 需要关联窗口时，沿用 `openWindowChild` 和 WebKit 提供的 configuration，让 WebKit 交付原请求。不要再手动加载一次网址。

## 窗口、选中页和网页状态

- [LittleWindowCoordinator](../../source/Sources/ArcReplicaKit/Application/LittleWindowCoordinator.swift) 按 BrowserStore 复用普通窗口。批量外链依次追加并选中最后一页。私密窗口及其子窗口保持独立。每个 `LittleTab` 持有自己的 BrowserSession、来源 Space、地址草稿和活动时间。窗口复用不能合并各页的 Profile 或网站存储。
- [LittleView](../../source/Sources/ArcReplicaKit/Features/LittleArc/LittleView.swift) 单页保留紧凑工具栏，第二页开始显示 [LittleTabStrip](../../source/Sources/ArcReplicaKit/Features/LittleArc/LittleTabStrip.swift)。复用 TabGlyph、悬停样式和稳定的标签 ID。窄窗应让选中标签滚入视口，保留「+」和全部标签菜单。页面标题变更要通知临时页面观察者。
- 工具栏可用 `.id(tab.id)` 重置编辑状态，保持下方 [BrowserPane](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) 的宿主稳定。`LittleWindowSession.select` 在 SwiftUI 下一帧前调用 `WebPageHost.display`，将旧页面停放在同一窗口、让新页面先挂载再加载。切换时不要 dispose、重建控制器或重载 URL。回切后用未提交表单、控制器身份和可见宿主一起判断是否保留页面。
- 地址栏、前进后退、刷新、检查器都以当前小窗的选中页为准。若加载结束后刷新仍灰，检查 [NavigationHoldControl](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserToolbar.swift) 是否直接观察 BrowserSession，核对原生按钮绑定的 session 和 isEnabled。停放的页面不应成为检查器目标。

## 关闭、移入和归档

- [按键](../../source/Sources/ArcReplicaKit/Application/AppDelegate+Commands.swift) 按事件窗口分发，[菜单](../../source/Sources/ArcReplicaKit/Application/AppDelegate+Menus.swift) 按 keyWindow 分发。复用 `effectiveShortcut` 和 `performTabCommand`。默认 ⌘T 新建、⌘W 关闭当前页、⌃Tab 和 ⌃⇧Tab 循环、⌘1 至 ⌘8 按序选择、⌘9 到最后一页。关闭后台页不改变选择，关闭当前页优先选右邻，最后一页关闭才关窗。⇧⌘W 和窗口关闭按钮处理整窗。
- ⌘O 默认移入该页来源 Space。选择其他 Space 时用 [BrowserStore.promoteTransient](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift)，跳过二次分流，在目标 Space 复用匹配标签。跨 Profile 只交付地址。成功后仅移除该页且不重复归档，失败保留原页。
- 复用已有归档计时器和 `archiveIdle`，按标签检查闲置时间。保护当前关键窗口的选中页、加载中和需要持续活动的页面。整窗关闭由 `finish` 收集剩余网页并释放控制器。退出时将 `tabsForQuit` 写入最终快照，取消退出不应污染实时归档。空白页、私密页不入库。保留 `fromLittleArc` 供资料库筛选，恢复时核对来源 Space。

## 无头验收

仅更新技能时核对链接、命令和代码契约即可。改动应用源码时，按项目构建约束复用已有缓存。以下入口在项目根目录运行，验收脚本使用已有应用包，不会自动编译。

```sh
/usr/bin/arch -arm64 make build
ARC_REPLICA_UI_REPORT_DIR="$PWD/source/.build" /usr/bin/arch -arm64 python3 -B tools/validate_runtime.py --little-arc
shasum -a 256 'source/.build/Arc Replica.app/Contents/MacOS/ArcReplica'
```

- 对照 [专项检查](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+LittleArc.swift) 和 [验证入口](../../tools/validate_runtime.py)。确认 `little-arc-checks.json` 的 `failed` 为 0，`executable_sha256` 对应实际应用。按报告中的 artifacts 查看 settings、toolbar、tabs、overflow 截图，核对单页、双页和七标签窄窗。不要固定断言总数。
- 复用临时会话、非持久化 WebKit 和 GapProbeServer。隐藏 SwiftUI 窗口可能没有可用的辅助功能树，设置用实际 Binding、撤销及离屏截图验证。网页链接用 [IntegrationRunner.clickElement](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift) 直接交给隐藏的测试视图。改标题或表单前用 `waitForDocument` 等目标 DOM 到位，仅看 URL 和 loading 可能仍命中上一份文档。
- 根据改动补跑同一脚本的 `--space-cookies`、`--web-context-menu` 或 `--page-find`。全局快捷键检查用临时组合键验证注册与释放，不能据此声称已从其他前台应用实按。保持无头隔离，不接管日常窗口。
