---
name: arc-replica-development
description: arc-replica 原生 macOS 浏览器的开发、排障、构建与验收。涵盖工作区与分屏、更改图标里的纯色方块或圆形与色值输入、工具栏页面菜单及其功能行样式、网页右键里检查元素要换成同一套功能行、左上角后退与前进长按显示当前页会话历史、重新载入长按选择载入方式、页面菜单芯片行点击无反应、地址栏漏显示 IP 端口、地址栏与页面之间的空带、收藏格上盖着一整块预加载网页、切换标签后下半截被空蒙层挡住、切走或离开前台后刚看过的页面保持活动、更旧的页面和内存吃紧时更早挂起、到点才允许 WebKit 回收、Tag 与保持Active、任务管理器、常驻网站和页面回收、网站自动化步骤编排与启用暂停、cURL 复用当前标签页 Cookie、响应弹框与 JSON 格式化、快捷键与焦点、跟随原版 Arc 时意外切换 Space 或收起侧栏、WebKit 导航、请求头含非 Latin-1 字符时接口报 Type error、或头值里的控制字节让网关回通用 400（站点可能显示成「网络拥挤」）、点击按钮后 ChunkLoadError 或动态 import 失败、about:srcdoc 里带 nonce 的脚本被内容安全策略拒绝、按 Space 隔离 Cookie 与设置排障、后台网页与 GPU 占用、WebKit 挂起异常、主线程 SIGSEGV、脚本或动画帧超时、窗口套件停住没有检查 JSON、侧栏加 Tag 时主线程停在事件循环、启动后加载打了 Tag 的网站、侧栏选中浅槽与 Tag 胶囊、侧栏悬浮提示要显示域名且不要写出完整网址、文件夹行缩进与折叠计数、侧栏方向键走行与焦点环、文件夹右键菜单与拖放反馈、设置改动后的撤销提示与作用范围、左下角 Space 图标停下约 200ms 就切换、下载和登录状态、Arc 配置继承及离线接管、ArcCore 适配、扩展、性能、核心 UI 自动化回归、Dock 与应用图标的底色和字母颜色，以及配套的原版 Arc 链接去重工具；界面的颜色、圆角、阴影与动效令牌；设置页的章节与目录；源码已改但安装版或测试仍是旧界面、正常退出更新与后台启动。
---

# Arc Replica 开发与逆向

本技能随项目保存。项目根目录是本文件所在目录的 `../..`；下文命令默认在项目根目录执行。先读 [README](../../README.md) 确认实现状态，按当前任务读取对应参考，避免重跑已经完成的逆向或个人数据导入。

## 保留已确认的选择

- 本项目用户已选择“完整继承 Arc 现有配置，之后独立保存”。沿用 `ArcConfigurationPolicy` 的独立模式；“继续”“完全复用”不代表重新开启自动跟随。只有用户后续明确改变选择时才调整模式。
- 用户明确要求「永远不要动登录逻辑」。做性能优化和代码精简时，保留凭据回填、Cookie 续期、Profile 隔离和签名权限。共享文件如 `BrowserStore.swift` 可按方法与基线比对，复用既有登录回归验收。
- 复用 `ArcConfigurationReader`、`ArcConfigurationImporter`、`ArcConfigurationVerifier`、`SessionPersistence`、`StateRepository` 和现有 Profile 复制工具。修改覆盖同一职责的实现，避免建立第二套解析器、会话模型或导入链。
- 按 Core、Design、Kit 的现有职责扩展功能；开发脚本共用 `tools/arcdev`，资源使用同一份设计输入。模块、品牌或目录重构不能改变既有会话身份和 Profile 隔离。
- 原 Arc 数据作为只读来源。个人配置和 Chromium 副本存放在用户的私有 Application Support 目录，覆盖复刻版会话前沿用现有备份逻辑。源码、技能、测试夹具和交付件不收录真实 URL、标题、Cookie、密码或网站存储正文。
- 正式应用默认使用 WebKit；ArcCore 已有独立宿主与临时本地工作区验收入口，完整原账号兼容仍未实现。包内或私有 ArcCore 副本只保证实验入口在原应用移除后仍能找到框架。分别报告“原字段已保留”“运行行为已实现”“原生用例已通过”，依据实际证据描述完成度。离线导入、Cookie 解密和网站仍接受会话不能混报，见[离线接管与完成度](references/offline-takeover.md)。
- 本项目本机源码安装已选择本地 ad-hoc 签名、无需公证。沿用这一选择，保留现有会话和 Profile；后续明确要求改变分发方式时再调整。
- Mac「密码」或 iCloud 钥匙串走 `.systemFillPassword`（默认 `⌥⌘⇧\`），由用户在系统选择器中解锁并选择账号。本机 ad-hoc 版本已验证能打开该面板。登录框下的账号建议和浏览器通行密钥授权各有接入条件。
- 内置密码库共用 `CredentialStore` 和 `CredentialVault`（AES-GCM 文件，密钥在钥匙串）。资料库“密码”页管理登录项，网页内用 `.fillPassword`（默认 `⌘⇧\`）手动回填。远程 HTTP 支持手动保存和回填，按来源与 Profile 匹配。见[内置密码库保存与站点范围](references/credentials-and-passkeys.md#内置密码库保存与站点范围)。
- `scheduleAutoFill()` 仅在允许自动回填的来源上填入唯一匹配项。两个字段都为空时才填入，保留当前焦点，导航时取消任务。回归用例为 `Load fills a saved login without a command` 和 `Auto-fill leaves a typed username alone`。
- 遇到「申请访问通行密钥」或 `codesign` 请求使用 `privateKey`，先区分签名私钥、浏览器授权和网站登录。按[安装包只读核验](references/passkey-signing-troubleshooting.md)检查实际 Replica；缺少能力且无获批构建时停止，不尝试自签或修改系统信任。用户要求登录留在当前标签页时，密码回填、换浏览器登录都不算通过。

- 复刻版链接路由、云同步和侧栏 Type Travel 复用现有 `RoutingRule`、`CloudSessionSync` 和 `TypeTravel`。ad-hoc 签名用用户选择的同步文件夹，不把 iCloud entitlement 写进基础签名；密码库不上云。原版 Arc 的外链去重仍走独立辅助应用，两者不要混报。
- 网页里的字进了左下角「没有匹配」时，复用 `KeyboardFocus` 和 `BrowserStore.consumeTypeTravel`，不要另做底栏输入框或第二套按键监视。规则见 [网页键盘被侧栏抢走](references/routing-sync-and-type-travel.md#网页键盘被侧栏抢走)。
- 标签静音沿用 `BrowserTab.muted`，播放指示用运行时集合 `playingTabIDs`，不写进 `BrowserState`。静音同时改 DOM 媒体元素和 WebKit 私有页面静音位；音频验收必须用真实媒体夹具，见[标签静音与播放指示](references/runtime-and-performance.md#标签静音与播放指示)。
- 原版 Arc 的链接去重优先复用独立脚本与中转应用，不修改原版应用包或重新签名。脚本验证、应用安装、自动化授权、默认浏览器切换与真实默认链接投递是不同完成条件，不能混报；系统策略拒绝弹窗时先查日志，不反复引导用户寻找不存在的开关。

- 原版 Arc 搜索框粘贴网址后回车不经过默认浏览器中转；先确认真实操作入口。此需求复用 `Arc Command Bar Helper` 与共享脚本的 `reuse-only` 路径，并通过真实搜索框输入验收，不能用 `open -a` 或命令行脚本代替。用户已要求这两个 Arc 辅助应用登录后后台常驻；通过 `tools/manage_arc_helpers.py` 管理，Helper 默认请求启用并记住后续启停选择。授权与实际监听状态仍须针对最终安装版本核验；启动项已运行不等于去重生效，不将此选择推广到无关插件。

## 按任务读取

| 当前任务 | 参考 |
| --- | --- |
| 全面测试高频功能、工作区退出后恢复，或排查核心 UI 回归偶发失败；用户不要编译时沿用已构建的应用 | [核心 UI 自动化回归](references/analysis-and-delivery.md#核心-ui-自动化回归) · [地址栏焦点失败](references/analysis-and-delivery.md#地址栏在窗口测试中拿不到键盘焦点) |
| 窗口或下载套件停住、没有最终 JSON、侧栏复制链接或加 Tag 时主线程停在事件循环 | [Agent 验收](../arc-agent-checks/SKILL.md) |
| 为 Agent 添加或收窄自动化验收、改夹具页面、工作区场景、identifier 或失败探针 | [Agent 验收](../arc-agent-checks/SKILL.md) |
| 标签多时切换 Space 卡顿、⌘T 首次与后续耗时差异大、搜索选中屏外标签后看不见目标 | [Space 切换与命令栏延迟](references/runtime-and-performance.md#space-切换与命令栏延迟) |
| 点击左侧导航切 tab 慢，或切回已打开的网页后首字进了上一页 | [侧栏切换标签与首字归属](references/runtime-and-performance.md#侧栏切换标签与首字归属) |
| 切换标签后当前页下半截被空蒙层挡住，或停放中的预加载网页盖住正在看的页面 | [切页蒙层](../arc-tab-switch-mask/SKILL.md) |
| 切走或离开前台后刚看过的页面应保持活动，更旧的页面或内存发热吃紧时应更早挂起，到了隐藏窗口才允许 WebKit 回收 | [切回已打开的标签](../arc-tab-return-reload/SKILL.md) |
| Tag 自动保活、保持Active、任务管理器的状态与保留原因、预加载后未回收、无头验证页面生命周期 | [后台页面活动](../arc-background-activity/SKILL.md) |
| 设置里指定的网站地址离开后仍保留文档，或要把以某段文字开头的网址也这样留下，或要再增加、删掉一个这样的地址 | [一直保持打开](../arc-resident-websites/SKILL.md) |
| 下载回归关闭提示框时崩溃，或点「好」后自动化仍报失败 | [下载提示框的关闭验证](references/analysis-and-delivery.md#下载提示框的关闭验证) |
| 模块划分、依赖、图标与二次开发 | [结构与资源开发](references/structure-and-assets.md) |
| Dock 或应用图标要改底色、字母颜色，或要求再亮再深 | [应用图标颜色](../arc-app-icon/SKILL.md) |
| 按原版 Arc 截图调整侧栏底部、Space 圆点和行星图标，或侧栏变窄后加号被挤出 | [侧栏底部布局](references/structure-and-assets.md#侧栏底部布局) |
| 左下角 Space 要点一下才切换、鼠标停下就要切换、扫过图标连着切、拖拽或菜单开着也切了 | [Space 图标悬浮切换](../arc-space-hover/SKILL.md) |
| 左侧打了 Tag 的标签鼠标停上去就切换、想让它只预览或点一下才切，或悬浮切换开关在设置里找不到 | [设置章节与目录](../arc-settings-outline/SKILL.md#标记与文件夹) · [Space 图标悬浮切换](../arc-space-hover/SKILL.md) |
| 左上角收藏格位置出现一整块带滚动条的网页、竖排按钮看起来像网站自动化把收藏格样式搞坏、列表从这块下面才开始，或收藏格图标被大图撑出卡片 | [顶部收藏格](references/structure-and-assets.md#顶部收藏格) · [启动后加载打了 Tag 的网站](references/runtime-and-performance.md#启动后加载打了-tag-的网站) |
| 拖拽左侧导航改宽度、双击恢复默认，或分屏分隔条拖不动、松手后宽度没记住 | [侧栏与分屏拖拽宽度](references/structure-and-assets.md#侧栏与分屏拖拽宽度) |
| 侧边栏悬停展开、移出延迟收窄、选中 Tab 立即回到半宽、栏内移动又弹开或重新进入无法展开 | [侧边栏悬停与选中后收窄](../arc-sidebar-width/SKILL.md) |
| 网页有图标但左侧 Tab 显示地球、同一标签导航后仍显示旧图标 | [侧栏网站图标](references/runtime-and-performance.md#侧栏网站图标) |
| Change Icon、更改图标面板、纯色方块或圆形图标、色值输入、本地图片预览与重启后显示 | [侧栏自定义图标](references/structure-and-assets.md#侧栏自定义图标) |
| 按 Profile 修改归档时间、批量归档后撤销不全、保护当前分屏 | [Profile 自动归档](references/configuration.md#profile-自动归档) |
| 服务下线、原应用或支持目录消失后仍要继承、历史/密码/Cookie/图标/扩展/Boost 补齐 | [来源定位与离线归档](references/configuration.md#来源定位与离线归档) |
| `arc://` 内部地址打不开、被当成搜索词，或原生内核提示找不到 ArcCore | [内部地址与原生框架](references/configuration.md#内部地址与原生框架) |
| 判断离线接管是否彻底完成、报告 SHA 是否对应当前包、迁移检查读错文件名 | [离线接管与完成度](references/offline-takeover.md) |
| 离线主线已接上，但换机框架、Boost 只有夹具、补齐失败或进度仍看不见 | [尚未闭合时按同类处理](references/offline-takeover.md#尚未闭合时按同类处理) |
| 工作区、标签、Profile、后台配置读取、迟到结果、配置模式与独立副本 | [配置继承与私有副本](references/configuration.md) |
| 设置中启停与原版 Arc 实时同步、调整检查间隔、点击「立即检查」，或同步后本机跟着切换 Space 或分屏 | [实时同步与本机浏览位置](references/configuration.md#实时同步与本机浏览位置) |
| 处理同步冲突后网页草稿消失，或等待处理时对其他标签的修改被覆盖 | [同步冲突与网页草稿](references/configuration.md#同步冲突与网页草稿) |
| 复刻版网址打不开、网页白屏、进度条卡住或 WebKit 主框架反复重定向 | [WebKit 网页加载排障](references/webkit-navigation.md) |
| 页面壳子在、接口报 `Type error`、「网络异常」或「网络拥挤」，或控制台是网关的通用 400 页面；请求头里有中文、DEL 或其它控制字节 | [请求头非 Latin-1](../arc-request-headers/SKILL.md) |
| 点击页面按钮报 `ChunkLoadError`，或动态 `import()` 失败，消息是 `timeout`、`error` 或 `missing` | [动态分块加载失败](../arc-chunk-load/SKILL.md) |
| 页面停在加载或结账转圈，控制台是 `about:srcdoc` 上 `Refused to execute a script`，或 `'strict-dynamic'` 下动态脚本报 `Failed to load Stripe.js` | [内容安全策略里丢掉的 nonce](../arc-srcdoc-scripts/SKILL.md) |
| 网页内点击下载链接无反应、⌘ 点击丢失登录状态、固定标签跨站下载后留下空白预览 | [网页链接与附件下载](references/webkit-navigation.md#网页链接与附件下载) |
| 网页显示不全、滚不到页面顶端或其他边缘、缩放窗口或分屏后页面被裁切 | [页面边缘被裁切](references/webkit-navigation.md#页面边缘被裁切) |
| 运行一段时间后闪退，栈含 `swift_task_isMainExecutorImpl`、`SystemSegmentedControl` 或 WebKit 图层更新，报告有 HIE 线程 | [追查挂起前后的异常](../arc-background-activity/SKILL.md#挂起与恢复期间的崩溃) |
| 应用一点就退出、打开页面就崩、`NSUnknownKeyException`、`unknown class` 或 `.task` 执行器 `SIGTRAP` | [一打开就退出](references/webkit-navigation.md#一打开就退出) |
| 网页右键菜单缺少「检查元素」、点击后未打开 Web Inspector 或检查了错误窗格 | [网页右键检查元素](references/webkit-navigation.md#网页右键检查元素) |
| 网页右键功能行样式、Inspect Element 快捷键与改键提示、⌥⌘I 在分屏或独立窗口选错目标、停靠检查器被网页盖住 | [网页右键的功能行](../arc-web-context-menu/SKILL.md) |
| 安装本地 Chrome 格式扩展、导入 ZIP / CRX、弹窗 API 兼容、Profile / Space 隔离、重启恢复，或把扩展固定到地址栏 | [本地 WebExtension](references/web-extensions.md) |
| 固定后地址栏被挤满、收起的图钉丢了、又做成横滑，或拖动图标没有记住顺序 | [窗口变窄与拖拽](references/web-extensions.md#窗口变窄时收起) |
| 菜单不显示快捷键、快捷键抢了浏览器按键，或从菜单点开扩展没有弹窗 | [菜单快捷键与弹窗](references/web-extensions.md#菜单里的快捷键) |
| 右上角拼图或扩展图标上的红点、未读圆点，或要求去掉这个提示 | [拼图按钮不加红点](references/web-extensions.md#拼图按钮不加红点) |
| 按 Space 隔离 Cookie、配置子域、只看到续期、设置行重复或跨 Space 串号 | [跨 Space 的站点 Cookie](../arc-space-cookies/SKILL.md) |
| 已隔离站点的跨存储导航或下载重试 | [指定站点按 Space 隔离 Cookie](references/webkit-navigation.md#指定站点按-space-隔离-cookie) |
| 复刻版重复打开网址、输入后立即回车选错标签、分屏复用后焦点不对 | [命令栏与已有标签](references/runtime-and-performance.md#复刻版再次打开网址时定位已有标签) |
| PINNED 行尾没有 `×`、关闭按钮留白或轻微移动后点不动、固定页挂起与可恢复归档的区别 | [侧栏标签关闭按钮](references/runtime-and-performance.md#侧栏标签关闭按钮) |
| 已关闭固定标签的悬浮提示、移除与撤销、搜索后未滚到目标、拖放落点不清 | [侧栏固定项与搜索定位](references/runtime-and-performance.md#侧栏固定项与搜索定位) |
| 重启后左侧导航滚动条停在顶部、换 Space 后拇指位置串了、或滚到底之后新标签又把底部顶出视口 | [侧栏滚动条默认在底部](references/runtime-and-performance.md#侧栏滚动条默认在底部) |
| 展开的左侧标签导航自己收起、⌘S 连发把开关打回去，或跟随 Arc 后 `noChrome` 关掉侧栏 | [侧栏自己收起](references/configuration.md#侧栏自己收起) |
| ⌘S 切换侧栏时弹出保存网页或 Console.txt、快速连按重复切换、改键后节流失效 | [侧栏快捷键与 250 ms 节流](../arc-sidebar-keys/SKILL.md#切换侧栏的快捷键) |
| Today 标签按 `⌘D` 固定、Today / Pinned / Favorites 右键「复制链接」、复制了错误标签或不完整的网址，或「复制为 Markdown 链接」的转义与不可用条件 | [侧栏快捷键与右键复制链接](references/runtime-and-performance.md#侧栏快捷键与右键复制链接) |
| 侧栏右键添加或移除 Tag、重新继承 Arc 后标记丢失 | [侧栏 Tab 标记与行高亮](references/runtime-and-performance.md#侧栏-tab-标记与行高亮) |
| 左侧标签的选中态和 Tag 不和谐、琥珀色整行、标记贴边或暖色压到网址样式、收藏格或分屏组的高亮、网址样式底被看成当前页、已关闭的固定标签和打开的分不清、想只看打了标记的标签、选中底不跟着选择走或滑成了两块 | [侧栏标签的选中与 Tag](../arc-sidebar-tab-chrome/SKILL.md) |
| 左侧导航悬浮只有标题、悬停预览写出了完整网址，或要在提示里加上域名且不用显示全地址 | [侧栏悬浮提示](../arc-sidebar-hover-tip/SKILL.md) |
| 文件夹和标签分不清、展开或折叠时箭头和图标在跳、折叠了看不出有几项或装的是什么、嵌套层级看不出来、子项和上一级对不齐、文件夹右键缺菜单、拖进文件夹不自动展开、删除文件夹的确认框没写清会移走什么、开合时列表整张重画或滚动位置变了 | [侧栏文件夹行与层级](../arc-sidebar-folders/SKILL.md) |
| 侧栏不能用方向键走、回车打开后网页抢走键盘、想给侧栏加按键、焦点环和悬停分不清 | [侧栏键盘走行](../arc-sidebar-keys/SKILL.md) |
| 启动满 1 秒自动打开打了 Tag 的网站、后台加载没有请求，或加载时盖住当前页、抢走焦点 | [启动后加载打了 Tag 的网站](references/runtime-and-performance.md#启动后加载打了-tag-的网站) |
| 地址栏漏显示 IP 端口、Peek 和搜索候选里分不清同一 IP 的不同服务，或窗口测试读不到地址栏的值 | [IP 地址与端口显示](references/runtime-and-performance.md#ip-地址与端口显示) |
| 工具栏按钮布局、地址栏旁的「复制」「编辑」，或点击「前往」时自动去掉换行 | [工具栏按钮与地址栏复制](references/runtime-and-performance.md#工具栏按钮与地址栏复制) |
| 左上角后退或前进长按要看到当前页记录、点一行就跳过去，或重新载入长按要选从源站重新载入 | [导航按钮长按](../arc-navigation-hold/SKILL.md) |
| 右上角「在页面中查找」、重复按 ⌘F 取回焦点、三分钟闲置关闭、上下匹配或查找结果计数 | [页内查找](../arc-find-in-page/SKILL.md) |
| 地址栏下面有空白、顶栏和网页之间隔着主题色空带，或二维码浮层离地址行太远 | [地址栏下面的空带](references/runtime-and-performance.md#地址栏下面的空带) |
| 标签出声图标不出现、静音后网页仍在响、或重启后静音丢失 | [标签静音与播放指示](references/runtime-and-performance.md#标签静音与播放指示) |
| 给右上角「…」增加常用操作、与侧栏或主菜单共用命令、切换分屏后菜单作用到错误标签，或排查鼠标点不开菜单 | [右上角页面菜单](references/runtime-and-performance.md#右上角页面菜单) |
| 右上角菜单某些项要换成另一种样式、侧栏同类命令要一起区分、新增会打开面板或移回 Today 的命令，或网站自动化、网址二维码、移到 Today 点了没反应 | [功能行与普通行](references/runtime-and-performance.md#功能行与普通行) |
| 网站自动化以前能填现在没执行、预设和已保存规则难区分、重绘清空、规则丢失或恢复、管理中心、录制、变量、网址匹配与快捷指令去重 | [网站自动化诊断与恢复](../arc-website-automation/SKILL.md) |
| 编排网站填写、点击与等待步骤，添加类似钉钉字典的预设，排查路由切换和重复执行，或右上角点了没打开编辑器 | [网站自动化步骤编排](references/website-automation.md) |
| 网站自动化逐步启用或暂停、只运行第 3 步、全部暂停后保存、重访仍发请求或跳过步骤后编号错位 | [启用与暂停步骤](references/website-automation.md#启用与暂停步骤) |
| 网站自动化新增「执行 cURL」参数、确认是否自动带 Cookie、排查登录更新后仍用旧会话或重复提交 | [执行 cURL](references/website-automation.md#执行-curl) |
| cURL 执行结果没弹出、JSON 未格式化、查看原文或复制、多条响应选错步骤 | [响应弹框与 JSON 格式化](references/website-automation.md#响应弹框与-json-格式化) |
| 无头验收网站自动化开关、请求次数、步骤编号和结果截图 | [网站自动化无头验收](references/website-automation.md#无头验收) |
| 右上角菜单、侧栏右键或命令面板生成当前网址二维码 | [当前网址二维码](references/runtime-and-performance.md#当前网址二维码) |
| 右上角分屏按钮的确认提示、分屏开启/关闭前弹窗、危险操作确认的分层 | [工具栏按钮与地址栏复制](references/runtime-and-performance.md#工具栏按钮与地址栏复制) |
| 资料库设置里「清除本站登录」或「清除所选数据」没有确认、确认文案和实际删除范围不一致，或自动化卡在确认框 | [资料库设置里的删除确认](references/runtime-and-performance.md#资料库设置里的删除确认) |
| Little Arc 小窗、水平 Tab、外链打开多扇窗、⌥⌘N、移入 Space、逐页归档和无头验收 | [Little Arc 小窗与水平标签](../arc-little-arc/SKILL.md) |
| 复刻版按域名把链接送到 Space 或 Little Arc、文件夹云同步、侧栏打字跳转 | [链接路由、云同步与 Type Travel](references/routing-sync-and-type-travel.md) |
| 网页输入框打不进字、焦点被拉到左下角、侧栏出现「没有匹配」，或本地键盘监视器用类名判断后吞了别的窗口或文本框的键 | [网页键盘被侧栏抢走](references/routing-sync-and-type-travel.md#网页键盘被侧栏抢走) |
| 资料库「保存」灰显、带端口的 HTTP 地址，或保存后本站无候选 | [内置密码库保存与站点范围](references/credentials-and-passkeys.md#内置密码库保存与站点范围) |
| 登录项重名或大小写混淆、旧草稿覆盖、回填后编辑冲突或卡顿 | [登录项编辑冲突与回填写入](references/credentials-and-passkeys.md#登录项编辑冲突与回填写入) |
| 内置库保存提示跨标签互相覆盖、旧账号面板仍可操作 | [密码保存提示与账号选择](references/credentials-and-passkeys.md#多标签保存提示与账号选择) |
| 内置凭据库有候选但网页没有正确填入用户名或密码 | [凭据与通行密钥](references/credentials-and-passkeys.md) →「复刻版内置凭据库：排查双字段回填」 |
| 按 Profile 配置登录 Cookie 续期、重复观察者、清除范围、停用后重复续期、双标签切号或「直接退出」验收 | [登录 Cookie 维护与审查](references/credentials-and-passkeys.md#登录-cookie-续期站点按-profile) |
| 后台保存、退出、分屏缓存、窗口释放、命令、下载、历史、图标缓存与性能 | [运行时与性能](references/runtime-and-performance.md) |
| 别的应用在前台时网页进程和 GPU 仍持续占 CPU，后台页面让内存反复解压，打开页面后 `callAsyncJavaScript` `SIGABRT`、`beginFreeze` 或 `setAnimationsPaused` `SIGTRAP`，或动画帧脚本一直不返回 | [离开前台后的网页与 GPU](../arc-background-activity/SKILL.md) |
| 大工作区优化、命令栏首次候选慢、不同语言搜索结果有差异，或要判断一项提速是否拖慢切页 | [大工作区性能对照](references/runtime-and-performance.md#大工作区性能对照) |
| Arc Native Probe、实验内核适配、Objective-C ABI、Cookie、钥匙串与退出看门狗 | [原生运行时](references/native-runtime.md) |
| GitHub 等登录页无账号建议、密码快捷键无响应、分屏填错窗格、通行密钥或浏览器授权 | [凭据与通行密钥](references/credentials-and-passkeys.md) |
| 没有开发者证书、`privateKey` 弹窗、安装包权限缺失、签名被拒、GitHub 同标签页验收 | [通行密钥签名排障](references/passkey-signing-troubleshooting.md) |
| 原版 Arc 外部链接去重、中转应用、AppleScript、自动化 -1743、AMFI 排障与默认浏览器接管 | [原版链接路由](references/original-arc-link-routing.md) |
| 原版 Arc 搜索框粘贴网址回车、Switch to Tab、辅助功能、回车监听及 Helper 控制窗口 | [原版搜索框去重](references/original-arc-command-bar.md) |
| 构建版已修复但实际窗口复现旧问题、源码版重装、安装后验证与启动 | [源码安装](references/source-installation.md) |
| 正常退出并更新后在后台启动，或 `open -g` 仍抢焦点 | [后台启动与进程核验](references/source-installation.md#后台启动与进程核验) |
| 核对安装版 Cookie 隔离、无头截图和可执行文件哈希 | [安装版无头验收](references/source-installation.md#安装版无头验收) |
| 重装后隔离验收通过，正常启动却停在钥匙串弹窗、主窗口未出现 | [启动等待钥匙串授权](references/source-installation.md#启动等待钥匙串授权) |
| 更新「应用程序」时旧版开着未提交的密码表单或其他编辑面板，或正常退出被取消 | [旧版取消退出](references/source-installation.md#旧版取消退出) |
| Mach-O / Swift 分析、Ghidra、构建测试、交付或迁移方法到其他应用 | [分析、验收与交付](references/analysis-and-delivery.md) |
| 内容拦截、私密窗口、清除浏览数据、命令栏历史、截图、快捷键、站点搜索 Tab、空间主题、逐标签音量、本地画布、页内问答、局部截图、Today 整理、航班或图片搜索，以及其他本地降级；或这些能力的本地页面验收 | [原版功能缺口](../arc-feature-gaps/SKILL.md) |
| 审查一批功能迁移提交，判断哪些回归影响用户、哪些任务可沿用现有实现 | [迁移回归审查与验收入口](../arc-feature-gaps/references/regression-review.md) |
| 改界面颜色、圆角、阴影、悬停或动效，design-checks 报内联值，自绘的工具栏按钮读屏读出英文，或给卡片加阴影后 Space 配色检查失败 | [界面绘制](../arc-ui-paint/SKILL.md) |
| 给设置加一项、调整章节或目录、点目录的一章没滚过去、搜不到某个设置、想给标记或文件夹加开关，或给设置补界面检查 | [设置章节与目录](../arc-settings-outline/SKILL.md) |
| 改了设置没有任何提示、改错了退不回去、撤销把别的设置也回滚了、看不出一项设置对所有 Space 还是只对当前 Space 或当前 Profile 生效 | [设置改动的反馈](../arc-settings-feedback/SKILL.md) |
| 改完应用源码后单独复测界面，检查结果和改动前一模一样，或要确认检查的是哪一份程序 | [核心 UI 自动化回归](references/analysis-and-delivery.md#核心-ui-自动化回归) |

## 工作方式

1. 核对本次请求、工作树和相关源码。审视近期提交时，按指定日期读提交差异，并对照工作树确认问题仍存在。沿实际操作检查前后两步是否影响同一标签、请求或归档批次。按数据损失、误操作影响和触发频率排序，每项给出复现路径、可复用入口和验收依据。分析新样本时重新确认版本与指纹，按报告记录的可执行文件和环境引用验证结果。
2. 找到现有调用入口后扩展它。对未知格式保留原数据，并核查父子引用、排序、Profile 和焦点；来源暂时损坏时不以空状态覆盖当前会话。
3. 选择与改动对应的检查。夹具使用合成数据或临时会话；需要读取真实配置的验证必须保留原数据不变证据。文档或技能修改只做结构、链接与命令核对，无需触发个人 Profile 或钥匙串用例。改了应用源码再复测界面时先构建再跑检查，并核对报告里的 `executable_sha256` 确实换了。
4. 根据实际观察更新相关说明，交代验证范围及尚未完成的能力。节点数、文件数和测试数量随样本与实现变化，从当前报告读取，不写成永久常量。

推广到其他应用时复用“样本指纹 → 模型证据 → 运行时契约 → 隔离验证 → 可重做交付”的方法，重新收集该应用的格式与行为证据；Arc 字段和本项目用户选择只适用于这里。
