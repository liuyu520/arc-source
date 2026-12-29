# 网站自动化步骤编排

从当前标签的「… → 网站自动化」进入。左上角收藏格上若出现带滚动条的整页，不要改编辑器或收藏卡片的样式，见[顶部收藏格](structure-and-assets.md#顶部收藏格)。以钉钉字典为例，内置预设只提供填写步骤。要在填写后查询，可从页面选择「搜索」按钮。若还要展开异步结果，按下面的顺序编排。表里的结果选择器和按钮名来自本地测试夹具，实际页面应选用自己的可见目标。

| 步骤 | 动作 | 目标 |
| --- | --- | --- |
| 1 | 填写输入框 | 向 `key` 填入 `aflow_domain_config_path` |
| 2 | 点击按钮 | 搜索 |
| 3 | 等待元素出现 | `#results` |
| 4 | 点击按钮 | 展开结果 |

## 运行诊断、快捷指令与恢复

重访不执行、填写后消失、规则丢失、命令重复运行，先查[网站自动化诊断与恢复](../../arc-website-automation/SKILL.md)。管理中心、录制、变量、匹配范围和安装版检查也沿用该入口。下面保留步骤编排、同源请求和响应预览的实现细节。

## 启用与暂停步骤

每个步骤标题右侧都有开关。保存后，手动运行和自动重访只执行已启用的步骤。比如暂停填写和点击，仅启用第 3 步的 cURL，就只会发送该请求。运行期间如需中断，沿用「停止」。

- **保存后开关丢失**时，检查[步骤模型](../../../source/Sources/ArcReplicaCore/Domain/WebsiteFillRule.swift)的 `Step.isEnabled` 和 `prepared(for:)`。旧规则缺省为启用。整理字段或去掉 Cookie 时保留开关，调序移动整行。暂停步骤允许留空，非空 cURL 仍须通过同源和凭据校验才能保存。
- **暂停后仍有动作**时，沿[编辑器](../../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteAutomationEditor.swift)的 `step.isEnabled` 绑定检查[草稿](../../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteAutomationTarget.swift)与[执行器](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)。候选加载不能回填暂停的空行，添加 cURL 也不能移除它。全部暂停可「仅保存」，禁用「保存并运行」。保留 `onVisit`，但 `scheduleWebsiteAutomation` 只在有启用步骤时调度。重发提示同时取决于 `onVisit` 和 `hasEnabledCurl`。
- **进度、错误或响应步号错位**时，检查 `runWebsiteAutomation`。仅预检启用步骤，先枚举原数组再跳过暂停项，避免过滤后重编号。文档失效归到首个启用步骤。只启用第 3 步时，完成数是 1，响应仍显示第 3 步。

## 扩展现有实现

- **增加站点预设**时，在 `WebsiteFillRule.suggestion(for:)` 中匹配主机、路径和路由，返回编辑器草稿。保存沿用当前 Profile 的 `websiteFillRules` 和 `address(for:)` 生成的完整地址。查询串可以区分租户，片段可以区分单页应用里的表单。兼容旧配置时，将 `field` 和 `text` 解码成一个填写步骤并保留 `onVisit`，确保升级后不会多点一次按钮。[规则模型](../../../source/Sources/ArcReplicaCore/Domain/WebsiteFillRule.swift)
- **增加动作类型**时，从 `WebsiteFillRule.Step.Action`、编辑器的步骤行和 `performWebsiteStep` 入手。编辑器已有添加、移除、调序、候选选择和失败步骤提示。页面菜单与命令面板共用 `.websiteAutomation`，手动执行和自动重访共用 `runWebsiteAutomation`。[命令入口](../../../source/Sources/ArcReplicaKit/Commands/BrowserCommands.swift) · [编辑器](../../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteAutomationEditor.swift) · [执行器](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)
- **增加控件匹配方式**时，在共享的 `websiteControls` 中维护规则，让「从页面选择」和实际运行识别同一批控件。扫描范围是主文档和可见的同源 iframe。填写和点击都要求唯一匹配，重名时优先使用唯一名称或经验证的 `css:` 选择器。等待步骤接受 CSS，任一匹配元素可见就继续。保留填写对组合框、只读字段和凭据字段的过滤，用原生 value setter 更新文本并派发冒泡的 `input` 和 `change`。先用 `waitUntilLive()` 等待页面恢复，再通过 `invokeWebScript` 的参数传递目标和值，保留隔离世界与异常保护。[目标发现与执行](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)

## 执行 cURL

**确认是否自动带 Cookie 时**，以实际请求为准。用户只需输入 `curl '/curl/check'`。手动运行和自动重访都由当前标签页的 WebKit 在发送时附带目标 URL 可用的 Cookie，包括 HttpOnly。服务端通过 `Set-Cookie` 换发会话后，下一步会使用新值。编辑框不会显示自动附带的 Cookie。

- **保存时**，沿用 `Step.prepared(for:)` 和 `WebsiteCurlRequest.savedCommand`，移除粘贴的 `-b`、`--cookie` 和 `-H 'Cookie: …'`，避免旧值与实时会话混用。遇到 Authorization 等不支持的凭据时提示移除。
- **执行时**，保留解析阶段的来源校验和发送前与 `location.origin` 的比对。协议、主机、端口须一致。在当前 WKWebView 的隔离世界中复用 `fetch`，将 `mode` 和 `credentials` 都设为 `same-origin`。不要读取 `document.cookie` 拼请求头，也不要另建共享 Cookie 仓库。
- **排查未登录时**，先区分跨源被拒与服务器返回 401。后者核对当前 Profile、[Space 隔离](../../arc-space-cookies/SKILL.md)、Cookie 的 Domain、Path、Secure 和有效期。没有匹配 Cookie 时请求可以不带 Cookie。用本地夹具确认服务端收到的值，避免记录真实凭据。
- **扩展参数时**，复用[分词器](../../../source/Sources/ArcReplicaCore/Domain/WebsiteCurlLexer.swift)处理 bash 引号与转义，用[请求解析](../../../source/Sources/ArcReplicaCore/Domain/WebsiteCurlRequest.swift)校验参数和来源。检查 `savedCommand` 二次解析等价、旧 Cookie 不落盘。不要把整条命令交给 shell。没有启用的 cURL 时，新加请求默认关闭自动重访。

## 响应弹框与 JSON 格式化

- **未弹框**时，先确认操作是「保存并运行」，编辑器仍属于原页面，且本次收到 HTTP 响应。[请求执行](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteCurl.swift)先回传响应再判断 HTTP 状态，因此 4xx、5xx 有正文也能查看。超时或网络失败没有新响应，沿用失败提示。HTTP 错误、超时和取消均不得进入控件重试分支。停止运行不主动弹框。自动重访在工作流使用步骤响应变量时读取有界预览，响应不保存、不弹框。
- **切换或重看响应**时，复用 `WebsiteAutomationTarget.responses`。回调按原下标找到 `Row.id`，运行结束后 `presentedResponse` 选中最后收到响应的行。[结果视图](../../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteCurlEditor.swift)按原步骤顺序列出有响应的行。「查看响应」只打开已有结果。改步骤、切换开关或调序会清空结果，正文不写入规则。
- **JSON 没有缩进**时，先看响应类型是否允许文本预览，再看 `truncated`。每条预览最多 8192 字节。只对完整对象或数组使用 `WebsiteCurlResponse.formattedJSON`，即使服务端标为纯文本也按内容识别。截断或解析失败保留原文，空响应或非文本显示提示。步骤行复制原始预览，弹框复制当前选中的格式化文本或原文。

## 无头验收

改模型、地址匹配或解析时，运行 `/usr/bin/arch -arm64 make core-checks`，覆盖[旧规则、开关持久化和租户／路由隔离](../../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift)与[暂停请求的凭据清理](../../../source/Tests/ArcReplicaCoreTests/WebsiteCurlChecks.swift)。改执行器或界面后，从项目根目录构建并运行[本地 HTTP 夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+WebsiteCurl.swift)。

```sh
/usr/bin/arch -arm64 make build &&
  ARC_REPLICA_UI_REPORT_DIR="$PWD/source/.build" /usr/bin/arch -arm64 python3 tools/validate_runtime.py --website-automation
```

核对 `source/.build/website-automation-checks.json` 中 `failed` 为 0，`executable_sha256` 与受测程序一致。夹具使用隔离的 WebKit 存储和隐藏窗口，直接驱动草稿并单独渲染结果视图，未模拟前台菜单或开关点击。

| 场景 | 核对行为 | 同目录截图 |
| --- | --- | --- |
| 工作流与管理 | 检查不产生副作用、重绘补填、输入与响应变量、暂停、版本恢复、快捷键与命令栏去重、录制过滤 | [无头工作流检查](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+WebsiteWorkflows.swift) |
| 字典页预设、保存并运行、重新载入、切换路由与删除 | 核对落盘规则、输入事件和零提交，延迟出现的字段能填写，已有输入和重名字段受保护，删除后预设不会再自动运行 | 无头本地文档检查 |
| 保存粘贴的 cURL | 两种旧 Cookie 被移除，POST 只带有效的 HttpOnly 会话，下一请求带换发后的值 | `website-automation-checks.editor.png` |
| 全部暂停，保存再打开，只启用第 3 步 | 全暂停不调度，恢复后输入框与点击次数不变，只有第 3 步请求一次。重访跳过四类暂停动作 | `website-automation-checks.switches.png`、`website-automation-checks.resumed.png` |
| 多条响应中跳过第 3 步 | 数组和空响应仍可查看，默认选中第 4 步的 HTTP 409，后续请求未发出。另查截断、非法 JSON 和编辑后清空 | `website-automation-checks.response.png` |

## 防止误点与重复提交

- 「仅保存」结束当前编辑。「保存并运行」先核对编辑器捕获的控制器、地址和已保存规则，再写入来源 Profile，最后执行。即使第一步点击就跳转，规则也归属打开编辑器时的页面。执行失败后保留已保存的规则和失败步号，让用户能在原面板改正目标。[保存与运行](../../../source/Sources/ArcReplicaKit/Features/Browser/WebsiteAutomationTarget.swift)
- 目标暂缺或按钮尚未启用时，以 MutationObserver 和超时兜底唤醒当前步骤。填写后复查一次，只对被清空的框补填一次。名称歧义或 CSS 无效时停止。有界等待耗尽后也停止，避免重放先前已提交的点击。自动重访遇到不同的非空输入就停下整个流程，已有值等于目标值则继续。手动运行允许覆盖。[逐步执行与重试](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)
- 排查跳转后仍在点击，或同址提交反复触发时，检查 `scheduleWebsiteAutomation` 的地址去重和 `resetWebsiteAutomation(keeping:)` 的调用处。WebKit 完成加载和 SPA 路由变化都可能触发调度。每步核对地址及隔离环境中的文档标识，因为同一网址也可能已换成新文档。点击引发导航时保留已调度地址，避免在同址立即重跑。[导航生命周期](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) · [调度与取消](../../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController+WebsiteAutomation.swift)

## 从实际入口验收

- **右上角点了没打开编辑器时，先看菜单行。** 按[功能行与普通行](runtime-and-performance.md#功能行与普通行)核对这次点击。
- 仅在明确要求可见调试时，用 `/usr/bin/arch -arm64 make build` 更新应用，再用 `/usr/bin/arch -arm64 make window-ui-checks` 运行隔离窗口夹具。沿用 `checkWebsiteAutomation` 和 `checkWebsiteSteps` 从「…」进入原生编辑器。页面候选异步加载，等待原生菜单可操作，选完核对步骤里的目标。验收「仅保存」时核对输入仍为空、提交次数为零。[构建与检查命令](../../../Makefile) · [窗口用例](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)
- 验证运行结果时，在合成页面记录输入事件、提交值和点击次数。让按钮延迟启用，断言搜索只提交一次，结果可见后才展开。再分别覆盖自动重访遇到已有内容、等待期间切换路由、重名按钮失败后重新选取，以及点击跳转后规则仍保存在来源地址。[多步回归夹具](../../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner.swift)
