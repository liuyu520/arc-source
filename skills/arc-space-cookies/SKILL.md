---
name: arc-space-cookies
description: >
  在 arc-replica 的 WebKit 中按 Profile 配置指定网站的跨 Space Cookie 隔离。
  用于增删隔离域名、包含子域、同站多账号、设置里只看到续期或隔离行重复、
  修改规则后仍串号，以及无头验证设置与网站存储。单纯延长登录时间走 Cookie 续期。
---

# 按 Space 隔离 Cookie

## 配置入口

「设置 → Spaces 与 Profile → Profile 设置」里先核对「编辑 Profile」。**按 Space 隔离 Cookie** 默认展开，位于「标签页自动归档时间」下方、「登录 Cookie 续期站点」上方。设置搜索可输入「隔离」。用户只问在哪里配置时，说明入口和匹配范围即可。

- 输入网址后点「添加」或回车。已有项可「编辑 → 保存」或「移除」。当前标签属于所选 Profile、地址可解析且尚无同地址规则时，才显示「添加当前网站」。快捷按钮按完整主机添加，包含子域可通过编辑开启。
- 省略协议默认 HTTPS。协议与完整主机名忽略大小写，去掉末尾一个点，忽略端口、路径、查询和片段。默认不含子域，勾选后按点分隔的域名边界匹配。IP 不支持子域。用户说“网址开头”时，说明同一协议和主机下所有路径都会生效。
- 同一 Profile 的不同 Space 通常共享登录，命中规则的网站分开登录。受影响的页面会重新加载，未提交的网页内容可能丢失。首次隔离可能要分别登录。移除规则会重新使用共享存储，已有 Cookie 保留。设置支持撤销。
- [登录 Cookie 续期](../arc-replica-development/references/credentials-and-passkeys.md#登录-cookie-续期站点按-profile)控制有效期，[一直保持打开](../arc-resident-websites/SKILL.md)控制页面休眠。两者都不决定使用哪个网站仓库。

## 找不到入口或看到两份相同的列表

1. 核对正在运行的可执行文件路径、安装包和已验收构建的 SHA-256。相同版本号也可能是不同构建。只看到续期时，先区分旧进程、旧安装包和当前源码。用户授权更新后按[源码安装](../arc-replica-development/references/source-installation.md)操作。
2. 两行都显示隔离列表时，检查 [ProfileSettings.swift](../../source/Sources/ArcReplicaKit/Features/Settings/ProfileSettings.swift)。SwiftUI Form 中两个同级编辑器都写 `.id(profile.id)` 会复用错误的行。沿用 `isolation-` 与 `renewal-` 加 Profile UUID，既区分两行，又让切换 Profile 时重置编辑草稿。
3. 查看本轮渲染的 PNG。两条标题应各出现一次，隔离列表可见，续期入口仍在下方。渲染断言只检查生成了图片且窗口不可见，不能证明两行内容正确。

## 代码入口

- [BrowserProfile.spaceCookieSites](../../source/Sources/ArcReplicaCore/Domain/BrowserModels.swift) 缺失时由 `effectiveSpaceCookieSites` 读取 `SpaceCookieSite.defaults`，显式 `[]` 表示用户已清空。个人配置通过设置修改。仅在要求修改产品默认值时改 defaults，同步更新默认值测试。不要直接覆盖运行中的会话。
- [BrowserStore](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 用 `setSpaceCookieSites(_:for:)` 保存并提供撤销。检查旧会话、[重新导入](../../source/Sources/ArcReplicaCore/Configuration/ArcConfigurationPolicy.swift)和旧云快照，避免丢失已配置或清空的名单。地址复用 `ResidentWebsite.parse` 和 `SpaceCookieSite.matches`，同协议同主机去重。
- 调用 `isolatesWebsite(_:profileID:)` 时传入页面、来源 Space 或下载记录所属的 Profile。规则变化经状态观察器通知常规和临时页面，`synchronizeWebsiteSpace(rulesChanged:)` 仅在目标存储变化时重新导航。串号时沿[导航、标签复用与下载](../arc-replica-development/references/webkit-navigation.md#指定站点按-space-隔离-cookie)检查 Favorites、Peek、Little Arc、扩展和图标的来源。沿用 Profile 与 Space 的稳定存储映射，不复制或清空旧 Cookie。仅适用于 WebKit。

## 验收

从项目根目录复用匹配的 arm64 构建。仅更新技能或回答入口问题时无需构建、安装或重启。

- [核心检查](../../source/Tests/ArcReplicaCoreTests/SpaceCookieChecks.swift)覆盖默认项、协议、端口、尾点、相似主机、子域边界、序列化、去重和导入。修改默认项时也核对 [CookieLifetimeCheck](../../source/Sources/ArcReplicaKit/Diagnostics/CookieLifetimeCheck.swift) 的正反例，包括用户名、路径和查询中出现目标域名的情况。生产地址只做匹配，不访问公网。
- 构建包运行 `ARC_REPLICA_UI_REPORT_DIR="$PWD/source/.build" /usr/bin/arch -arm64 python3 tools/validate_runtime.py --space-cookies`。检查同目录的 `space-cookie-checks.json`、`.log` 和 `.profile.png`。安装包使用[安装版无头验收](../arc-replica-development/references/source-installation.md#安装版无头验收)，不要把构建包报告当成安装证据。
- [无头检查](../../source/Sources/ArcReplicaKit/Diagnostics/RuntimeUIRunner+SpaceCookies.swift)使用临时会话和非持久化 WebKit 存储。核对回环服务收到 A 的 HttpOnly Cookie、B 未发送该 Cookie、另一 Profile 规则未变、移除后恢复共享、撤销后原账号仍在。名单保存与重读可用此检查验证。它不覆盖真实按钮点击、生产账号或跨进程 Cookie 持久性。重启持久性测试沿用导航参考中的可见夹具，仅在用户明确允许可见调试时运行。
