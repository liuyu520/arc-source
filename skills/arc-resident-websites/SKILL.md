---
name: arc-resident-websites
description: >
  在 arc-replica 配置指定网站地址或网址前缀，使匹配页面在切走或系统压力升高时仍保留文档。
  用户说一直保持打开、residentWebsites、这个网站不要挂起、
  不要被杀掉、以某段文字开头的网址不要休眠或回收，或要再增加、删掉一个这样的地址时使用。
  只扩展现有的协议加完整主机名名单，以及已经在读这份名单的挂起、隐藏、保留和重新载入。
  不在代码里按域名写死例外，不把没点名的网站永远留在内存里。
---

# 一直保持打开的网站

项目根目录是本文件所在目录的 `../..`。单页保活见[保持Active](../arc-background-activity/SKILL.md)。普通页面的访问预算见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。本文件只规定怎样增减一个地址，以及哪些现有路径必须认同一份名单。

默认仍走那只访问时钟。不要改成所有页面都不挂起，也不要按 Today、Pinned、Favorite 或 Tag 再写一档。

## 只改这一份名单

名单在 [BrowserState.residentWebsites](../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)。设置「一直保持打开」调用 `addResidentWebsite` / `removeResidentWebsite`。解析在 [ResidentWebsite](../../source/Sources/ArcReplicaCore/Domain/BrowserModels.swift)。不要再写一个 `url.host ==`，也不要另做第二份名单。

用户给出地址时：

- 带协议就用 URL 里的那个。没写协议只当作 https，不要顺手加上 http。另一协议是另一项。
- 只存协议和完整主机名。端口、路径、查询和用户名不进名单。同一源不存两次。
- 主机比较忽略大小写，并去掉末尾一个点。这是 `ResidentWebsite.websiteHost` 的事，不要在名单里各写一份大小写。
- 举一反三只覆盖这个源的边界，不覆盖用户没点名的主机。`www` 或其他多出来的标签、长得像的主机，以及只出现在用户名、路径或查询里的文字，都不算。
- 回环夹具不要写进用户的名单。检查用 `example.test`。

已经提交的 http(s) 文档以这个地址为准。从名单里的网站走到别处，就可以按时钟休息；还没提交时看正在请求的地址，再没有才看标签上记下的地址。

用户点关闭仍然关闭。这份名单保护已打开的文档，启动加载仍由预加载策略决定。

## 只留住以一段文字开头的网址

同一个设置里另有「网址前缀」，调用 `addResidentWebsitePrefix`，删除沿用 `removeResidentWebsite`。前缀和整站地址存在同一份名单里，用 `ResidentWebsite.prefix` 区分，仍然只由 `keepsResident` 判断，不要另做第二份名单或第二处比较。

- 只留住这个主机上路径、查询和片段以这段文字开头的网址，同一网站的其他网址照常休息。比较按原样，区分大小写。
- 协议和主机沿用上面的规则：没写协议只当作 https，端口和用户名不进名单，主机忽略大小写并去掉末尾一个点。
- 先认主机，再看前缀。长得像的主机、多一个标签的主机、用户名位置写成这个主机，都不算。
- 只写到主机名为止的前缀就是整站地址，不另存一项。同一前缀不存两次；整站地址和它的某个前缀是两项。
- 不是 http(s) 地址、没有主机名的文字不收。

标识是 `resident-website-prefix`、`resident-website-prefix-add`。列表里前缀项显示完整前缀，并注明只留以它开头的网址。

## 每条自动路径都认它

不要只改 `_suspendPage:` 或只改隐藏。下面这些已经在读同一份名单，改行为时继续走它们，不要平行再写一份判断：

- [PageActivityPolicy](../../source/Sources/ArcReplicaCore/Domain/PageActivityPolicy.swift) 的 `resident` 始终阻止隐藏。仅在 critical 压力下允许闲置常驻页原地挂起。正在查看、播放、采集、画中画、等待导航或开启「保持Active」的页面仍保持活动。
- `retainedTabIDs`：过了隐藏窗口、暖预算是 0、发热到 critical，控制器仍留下。`keepsRunningWhenIdle` 用同一判断。
- 命中的文档将 `trackedVisitAge` 置空，从 `BrowserStore.scanVisits` 的共用时钟中退出。
- 名单一变，`BrowserStore.change` 用现有的 `applyPageActivity` 解冻，或把页面交回时钟。导航提交和加载完成也走这一条。
- 进程退出后，未隐藏的常驻页复用[后台恢复规则](../arc-background-activity/SKILL.md#只扩展这一处判断)，只自动重放一次 GET 或 HEAD。

设置文案只说「这个网站」，不要写成「所有网站」或「仅 HTTP」。标识是 `resident-website-address`、`resident-website-add`，删除是 `resident-website-remove-` 加该项的 id。

## 会话里的空和没有

旧会话没有这个字段，打开时当作空名单，不要因此拒绝读取。空数组是用户清空了；没有这个字段不是清空。

重新继承 Arc 时留下本机这份名单，见 `ArcConfigurationPolicy.prepareImport`。采用云端时，对方快照没有这个字段就保留本机名单；对方明确存了空数组，仍然清空。

此规则只用于 WebKit 的挂起和回收。原版 Arc 和实验 ArcCore 不要加同一份例外。不要把该主机写进 Cookie 隔离或登录续期名单。

## 边界检查

断言在 [PresentationChecks.swift](../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift) 的 `checkResidentWebsites`，并在 `checkPageActivityPolicy` 里确认常态下保持活动、严重压力下闲置页可原地挂起且仍不隐藏。继续保留已有正例和反例：

- 命中：主机本身、非默认端口加路径、协议或主机大小写不同、主机末尾一个点、用户名后面仍是这个主机。
- 不命中：另一个协议、多一个标签或换成相近主机、用户名位置写成这个主机但实际主机不是它、路径里只是出现这段文字。
- 临界压力下命中的页面和当前页仍留下，旁边的旧页面离开。拿掉 https 那一项后，同主机的 http 项不留下这个 https 页面。
- 旧会话缺字段仍能解码。重新继承后名单还在，并且没有被放宽。

网址前缀的断言在同一个文件的 `checkResidentWebsitePrefixes`：前缀下的网址命中，同主机的其他网址、小写路径、长得像的主机、另一协议不命中；只写到主机名等于整站；同一前缀不存两次；临界压力下前缀下的页面和当前页留下，旁边的页面离开，拿掉前缀后它也离开；前缀能存能读，旧条目缺 `prefix` 仍当作整站；重新继承后前缀不会被放宽成整站。

这些字符串只交给 `keepsResident`，不访问公网。用户说不要编译或打包时，改完名单、策略、保留和设置就停，并写明没有切页。否则 `make core-checks`。
