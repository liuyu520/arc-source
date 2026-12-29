---
name: arc-website-automation
description: >
  开发和排查 Arc Replica 内置的「网站自动化」。用于以前能填现在没执行、重访重复提交、
  规则丢失或恢复、单页应用重绘、工作流录制、变量、命令栏和快捷键、同源 cURL 及无头回归。
  不用于代操作日常浏览器、密码自动回填或普通网页测试。
---

# Arc Replica 网站自动化

项目根目录为本目录的 `../..`。先分清用户需要解释、修复代码、恢复一条规则还是更新安装版。排查默认只读，实际点击和网络请求可能改变业务数据。验证用隔离的隐藏 WebKit 和合成页面，保留登录逻辑、Cookie 隔离与日常标签。

## 面板里有步骤，为什么没执行

| 现象 | 优先核对 |
| --- | --- |
| 点菜单后没有面板 | 查[页面菜单的功能行](../arc-replica-development/references/runtime-and-performance.md#功能行与普通行)和活动控制器。排除临时页、隐私页、录制中或不支持的地址。 |
| 看见预填值和已启用的开关，但显示「尚未保存」 | 查 `savedRule`。`WebsiteFillRule.suggestion(for:)` 只生成草稿，删除规则后仍可能看到相同建议。「仅保存」不立即执行。勿将预设直接接入自动调度。 |
| 手动成功，重访无动作 | 按当前 Profile、地址匹配、全局暂停、规则暂停、启用步骤、`onVisit` 和手动变量依次排查。导入或复制的草稿默认暂停，录制完成会关闭重访。 |
| 有执行记录却没填，或填完又消失 | 看失败步号。`occupied` 保留不同的非空输入，`ambiguous` 要求唯一目标，`reset` 表示重绘后仍未保留填写值。不要自动清空用户输入。 |
| 重访多次点击、切换路由后继续执行 | 查 `scheduledAutomationAddress`、`runningWebsiteID`、文档标识和 `websiteClickMayNavigate`。同一网址也可能已换文档。只重试当前未完成的控件步骤。 |

「记录」按 Profile 和保存键筛选本次会话最近 100 条运行记录。浏览器重启、手动专用规则或没有命中时都可能没有记录。「检查」只核对当前可见控件、变量引用和请求格式，不填写、不点击、不请求。前一步操作后才出现的控件在检查时可能暂缺。参见[草稿与检查](../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteAutomationTarget.swift)及[执行器](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)。

## 先定位规则，再决定是否恢复

- 以 `WebsiteFillRule.address(for:)` 规范化当前页，用 [websiteMatches 与 websiteRuleKey](../../source/Sources/ArcReplicaCore/Domain/WebsiteWorkflows.swift) 查找。精确键优先，多个范围同时命中时停下，不能按字典顺序任选一条。区分页面实际地址和规则保存键，编辑宽泛规则时不能意外新增当前页的精确副本。
- 校验协议、主机和端口。「忽略指定参数」只移除选中的普通查询参数，「单页应用路由」也处理片段中的参数。其余编码、顺序和重复参数都保留。「路径与查询串」保留 `#/` 和 `#!` 路由。「路径前缀」按路径段匹配，`/work` 不匹配 `/workspace`。不要为了命中而去掉租户、身份或认证参数。
- 从[设置 → 网站自动化](../../source/Sources/ArcReplicaKit/Features/Settings/WebsiteAutomationSettings.swift)查看当前 Profile 的版本历史。本机每个 Profile 最多保留 40 个修改或删除前的版本。恢复前核对步骤、暂停、重访和快捷键，尤其是会点击或发请求的旧版本。离线编辑无需加载网页。复用 `saveWebsiteRule` 和 `replaceWebsiteRule` 的旧值校验，避免覆盖新编辑或其他地址。
- 查跟随和重新导入时看 [retainLocalHosts](../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift)，包括只有自动化规则的 Profile。查[云端采用](../../source/Sources/ArcReplicaCore/Sync/CloudSessionSync.swift)时区分缺少 `websiteFillRules` 和显式空字典，前者沿用同 ID 的本地规则，后者表示已清空。版本历史留在本机。旧备份里有规则只能证明当时存在，不能据此认定冲突处理删除了它。

### 旧版没有版本历史时

仅在用户要求恢复且已确认来源时处理。先只读比对实际会话、`.backup` 和同目录 `Backups`。核对 Profile ID、完整保存键、动作顺序、字段、启用状态和重访设置。旧版单字段规则与无开关步骤用[原模型](../../source/Sources/ArcReplicaCore/Domain/WebsiteFillRule.swift)解码。不要向日志或仓库输出个人网址、填写值、Cookie 和请求正文。

优先用现有编辑器或版本恢复入口。确需离线修复时，等日常实例正常退出后重读最新会话。已有同一规则就停止写入。遇到候选冲突、目标被重新编辑或明确删除意图不清，保留现状。复用 [StateRepository](../../source/Sources/ArcReplicaCore/Persistence/StateRepository.swift) 校验并备份当前会话，只恢复已确认的一条。写前复核文件未变和实例未重启，写后重新解码，确认没有重复键、其他配置未变。不要整份回滚旧会话。

## 按改动选择入口

- **动态页面、暂停、cURL 和响应**沿用[步骤编排与请求处理](../arc-replica-development/references/website-automation.md)。监听只唤醒有时限的重试循环。填后复查，最多给空框补填一次。执行中的地址、规则、编辑器或文档变化时停止。不要重放已经发出的点击或请求。
- **命令栏与快捷键**从 [CommandPalette](../../source/Sources/ArcReplicaKit/Features/CommandBar/CommandPalette.swift) 的 `> 名称` 和 `⌃⌥⌘1–9` 进入[同一启动流程](../../source/Sources/ArcReplicaKit/State/BrowserStore+WebsiteAutomation.swift)。核对快捷键冲突、当前 Profile、已有标签复用、新页面就绪和 `websiteLaunch` 对重访的抑制。启动命令期间切页不能继续操作原页面。
- **录制**复用[录制器](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteRecording.swift)及 `websiteControls`、`choices()`。仅收可信输入和点击，合并同一字段的连续编辑，排除凭据和验证码。动态按钮有唯一 ID 时才自动插入等待。切页或导航取消，最长 5 分钟。草稿需检查后再保存，录制中的实际点击会立刻生效。
- **变量**仅对启用 `useVariables` 的填写步骤使用[解析器](../../source/Sources/ArcReplicaCore/Domain/WebsiteVariables.swift)。旧文本默认按原文处理，插入结果不递归展开。`{{input}}` 和 `{{clipboard}}` 仅手动确认后读取。`{{step1.response.0.id}}` 按原步骤从 1 编号，数组下标从 0 开始。先校验引用指向已启用的前序请求，再从未截断 JSON 读取标量。长整数保留精度，禁止把结果拼入 cURL、选择器或运行记录。

## 验收边界

按[无头验收](../arc-replica-development/references/website-automation.md#无头验收)选择既有测试。模型看[匹配与版本](../../source/Tests/ArcReplicaCoreTests/WebsiteWorkflowChecks.swift)和[变量](../../source/Tests/ArcReplicaCoreTests/WebsiteVariableChecks.swift)，交互看[工作流夹具](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+WebsiteWorkflows.swift)。覆盖首次保存、重访、离开再返回、重绘补填、保护手输值、删除后不执行、指令去重和检查零副作用。用 `loadHTMLString` 测重访时先载入另一文档并等待完成，避免同一片段地址仍停在旧文档。

更新安装版时复用[安装版无头验收](../arc-replica-development/references/source-installation.md#安装版无头验收)中的 `run_app_check`，改用 `arguments=('--website-automation-only',)` 和独立报告名 `installed-website-automation-checks`。检查实际包路径、签名、arm64、测试非空、失败为零且 SHA-256 与受测文件一致。改动挂起恢复时再单独跑 `--page-activity`，逐项报告失败。不把历史通过数当阈值，也不把合成页面通过写成已在真实站点操作。
