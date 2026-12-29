# 原版 Arc 搜索框回车去重

适用于原版 Arc 中 `⌘T → 粘贴已有页面的完整网址 → 普通回车` 仍新建标签，以及 Arc Command Bar Helper 的开发、授权、启动和验收。外部链接入口另见 [原版链接路由](original-arc-link-routing.md)。

## 先确认真实入口

- 先确认截图属于原版 `/Applications/Arc.app` 还是本项目复刻版，再区分“搜索框输入回车”“点击 Switch to Tab 候选”“外部应用点击链接”“网页内打开新标签”。不能仅凭新标签现象确定调用路径。
- Arc Link Router 和默认浏览器设置不处理 Arc 内部搜索框的回车。显式 `open -a` 成功不能证明搜索框去重生效，修改默认浏览器也不能修复此入口。
- 本次用户已允许尝试独立的辅助功能程序；沿用不修改原版 Arc 安装包、不重签原版 Arc、不先创建再关闭重复标签的约束。新增权限、启动项或扩大监听范围时仍须说明并确认，不将本次同意扩展为永久授权。

## 复用现有实现

- [arc_command_bar_helper.swift](../../../tools/arc_command_bar_helper.swift)：独立 AppKit 辅助程序，安装目标为 `/Applications/Arc Command Bar Helper.app`，bundle ID 为 `local.arc-replica.command-bar-helper`。不是对 Arc 二进制的补丁。
- [arc_open_url.py](../../../tools/arc_open_url.py) 的共享 `SCRIPT`：第三个脚本参数 `reuse-only` 使未命中返回 `not-found`，不创建标签；已有 CLI 不带该参数时仍保留原有创建逻辑。该参数是内部 AppleScript 接口，不是 CLI 的 `--reuse-only` 选项。
- Helper 打包共享脚本为 `Contents/Resources/open-url.applescript`，调用 `window` 范围的 `reuse-only`。不要建立第二套标签匹配或先创建再去重的链路；修改 Python 源码不自动更新已安装应用资源。
- 首窗口为隐私窗口时，`reuse-only` 返回 `not-found`，不跨到普通窗口找标签；普通窗口的搜索范围仍是 Arc 当前暴露的标签，不保证跨 Space/Profile 全覆盖。

## 识别与事件处理边界

当前 `commandField()` 同时要求：

1. 前台应用 bundle ID 为 `company.thebrowser.Browser`。
2. 焦点元素为 `AXTextField`，直接父元素为 `AXWindow`。
3. 占位文字精确为 `Search or Enter URL...` 或 `Search or Enter URL…`。

不要仅靠“某个文本框”或截图坐标拦截。不同语言、Arc 升级或结构变化时先只读探测，不能为提高命中率退化成任意网页输入框监听。

- 只处理完整 HTTP(S) URL 和无 Command/Control/Option/Shift 修饰的 Return/小键盘 Enter；搜索词、缺少协议、含账号密码或内部空白/控制字符的输入不处理。根空路径补 `/`，查询和 fragment 不主动合并；不要承诺所有 URL 表示法都等价。
- 事件回调捕获合格回车后，异步执行共享脚本；命中选择原标签，必要时只在原搜索框仍保持相同 URL 时发送 Escape。
- 未命中仅在同一焦点元素仍包含相同 URL 时回放原生 Return；用 synthetic marker 避免再次截获自身事件。焦点变更、脚本失败或结果异常时不盲目重试，不把 Return 投递到其他应用或网页输入框。
- `CGEvent` 事件监听失效会记录 `event-tap-disabled`；不能凭进程存在或 `eventTap` 非空认定正在处理。当前诊断 `mode` 和 `eventTapEnabled` 使用实际 tap 启用状态，`handlingRequested` 表示用户意愿，不表示权限就绪。启用意愿为真时每五秒尝试恢复，后台不触发授权弹窗；结合控制窗口和新回执检查。
- 诊断只保存角色、子角色、子控件角色和已知占位文字的布尔结果，不保存任意标签、网址或输入正文。处理时 URL 仅用于内存中的匹配；不得为排错增加键盘内容、剪贴板或网页正文日志。

## 授权、启动和可见控制窗口

- Helper 需要它自身的辅助功能权限与控制 Arc 的自动化权限。终端、`osascript`、Arc Link Router 的权限不等于 Helper 的权限。
- 初版只有菜单栏入口时用户可能看不到图标。手动打开当前应用显示“Arc 搜索框回车去重”控制窗口；登录项传 `--background`，不显示窗口、不抢焦点，再次打开应用仍可显示控制窗口。
- 控制窗口提供“打开辅助功能设置”“启用回车去重”“停用回车去重”“退出程序”。关闭窗口不会退出；主动退出不在本次登录中强行拉起，下次登录再启动。停用选择持久保存在该应用的 `handlingEnabled` 用户偏好中，登录后不擅自启用已明确停用的处理。
- 用户后续明确要求相关 Arc 辅助程序常驻和随登录启动。Helper 首次默认请求启用，权限就绪后恢复监听；不是之前“每次启动手动启用”的版本。常驻不等于强制物理内存锁页；系统仍可压缩/换出内存。不宣传为修改了 Arc 原生行为。
- 本地 ad-hoc 程序替换后曾失去辅助功能授权。先完成需要的构建，再对最终安装身份授权，避免反复重签、重装造成授权漂移；禁止直接改 TCC 数据库。
- 构建/交付需生成 Info.plist（上述身份、可执行文件 `ArcCommandBarHelper`、`LSUIElement`、`NSAppleEventsUsageDescription`）、共享脚本资源和 `com.apple.security.automation.apple-events` entitlement，再签名并验证。使用 `tools/manage_arc_helpers.py install-helper --replace` 构建并备份替换 Helper，不将外部 Router 安装器当作 Helper 安装器。
- 更新前备份旧辅助应用，确认旧进程退出后再启动最终版本。曾出现替换后立即 `open` 返回 `-600`：先核对进程、签名和崩溃证据，再启动，不盲目重建或重置权限。

```bash
open '/Applications/Arc Command Bar Helper.app'
pgrep -fl ArcCommandBarHelper
codesign --verify --strict --verbose=2 '/Applications/Arc Command Bar Helper.app'
```

## 登录常驻管理

```bash
python3 tools/manage_arc_helpers.py install-helper --replace
python3 tools/manage_arc_helpers.py enable
python3 tools/manage_arc_helpers.py status
# 撤销单个或两个受管登录项，同时停止其受管进程：
python3 tools/manage_arc_helpers.py disable --only helper
python3 tools/manage_arc_helpers.py disable
```

- 只管理 `local.arc-replica.command-bar-helper` 和 `local.arc-replica.link-router` 两个用户级 `~/Library/LaunchAgents/` 定义；`RunAtLoad`、`KeepAlive.SuccessfulExit=false`、十秒节流。直接运行最终应用可执行文件，避免 `open` 包装器退出触发重启循环。不会启动原版 Arc 直到确有路由事件，也不更改默认浏览器。
- 通过精确可执行路径停止旧实例并等待退出，避免两个 AX tap 同时吞键；安装前编译签名并备份旧应用，失败不继续启动新实例。不使用匹配所有 Arc 的 `pkill`。
- 后续部署观察：两个服务由 launchd 运行、无重复实例；对空闲 Router 做一次有范围的异常退出后实际恢复。更新 Helper 后辅助功能授权失效，诊断正确显示 `accessibilityTrusted=false`、`eventTapEnabled=false`，故当时不能宣称新版本搜索框功能已通过。需用户重新允许最终应用，再核验监听及真实搜索框；没有实际注销/重启验收，不把 launchd 注册通过写成已重启测试。
- 举一反三仅沿用生命周期原则：按明确应用范围、自愿可撤销、尊重停用、权限不足不拦截、无输入内容日志。不要将用户对这两个应用的请求扩大为所有浏览器插件开机启动；Router 保留未命中新建逻辑，不能全局改为 `reuse-only` 而丢失外部链接。

状态文件位于 `~/Library/Application Support/Arc Command Bar Helper/`：

- `diagnostic.json`：辅助功能是否获准、Arc 是否前台、诊断/处理模式及可选的焦点结构。
- `last-result.json`：最近的 `event`、`result`、`time`。每次操作需与基线 event 比较，旧的 `reused` 不证明本次成功。常见失败包括 `accessibility-denied`、`automation-denied`、`event-tap-denied`、`event-tap-disabled`、`focus-changed-no-action`、`automation-failed-no-retry`。
- 诊断仅在内容改变时写入，修改时间较旧本身不证明主线程阻塞。若窗口反馈与文件不一致，先重新核验权限、进程和新回执，确有阻塞证据才进行线程采样。

## 必须通过真实搜索框验收

1. 启动临时本机 HTTP 服务，创建唯一目标路径和另一条对照路径；测试前记录原活动标签。只把临时验收数据放在私有用户状态目录，不提交个人标签清单或网址。
2. 在 Arc 打开目标测试页和对照页，服务端确认真实请求；把焦点移到对照页。记录全部标签 ID 基线、原目标标签 ID、活动标签及 Helper 回执 event。已有脚本可用于准备标签，但不能用于替代待验收操作。
3. 请用户实际执行 `⌘T → 粘贴目标 URL → 普通回车`，不点击 Switch to Tab 候选。如果系统拒绝终端模拟按键，转由用户操作，不绕过权限。可等待新 event；超时只说明待操作/待诊断，不冒充失败或通过。
4. 同时验证：出现新的 `reused` 回执、原目标标签仍唯一且 ID 不变、全部标签 ID/数量不变、活动标签从对照页切到原目标页。结合服务端请求核对无再次导航；仅有“标签数没变”不足以证明切换成功。
5. 按唯一测试 URL 关闭自己创建的测试标签，恢复原活动标签；停止服务前核对 PID 对应测试服务身份，不误杀其他进程。只保留必要的私有验收结果。
6. 未命中回退、搜索词/网页输入框不拦截、修饰键、隐私窗口、不同 URL 表示及升级后的兼容性分别验证，不拿命中单例冒充全部通过。

本次对话已实际观察：用户在搜索框粘贴测试网址并回车，产生新 `reused` 回执；全部标签 ID 相同、原目标唯一且处于活动状态、焦点从对照页移回，标签数无变化，服务端没有目标页的第二次请求；两个测试标签已清理，原焦点已恢复，临时服务已停止。这只证明当时版本的真实命中路径，不证明自动启动、其他未测分支或未来运行状态。历史验收数字、临时端口和网址不应写成固定测试常量。
