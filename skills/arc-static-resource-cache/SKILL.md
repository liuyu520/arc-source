---
name: arc-static-resource-cache
description: >
  在 arc-replica 让指定网址前缀开头的静态资源由应用缓存直接提供，避免每次重新下载。
  用户提到资源缓存、staticResourceCacheRules、静态资源缓存、按前缀或域名缓存、
  这个脚本每次都重新下载太慢、cdn/assets 不要重下，或要增删、改有效期、清空这类规则时使用。
  只扩展已有的规则名单和共用的一份磁盘缓存。不拦截 `<script>`、`<link>`、`<img>` 等标签请求，
  不向跨源页面提供缓存内容，不另写第二份缓存或按域名写死例外。
---

# 按网址前缀缓存静态资源

项目根目录是本文件所在目录的 `../..`。分块加载失败见[动态分块没有元素 error](../arc-chunk-load/SKILL.md)，章节顺序见[设置目录](../arc-settings-outline/SKILL.md)。本文件只规定规则怎样增删、哪些请求经过这份缓存，以及怎样验证。

## 先说清它管什么

这份缓存只接管页面脚本用 `fetch` 发出的请求，而且必须同时满足：与当前页面同源、GET、没有正文、地址命中规则、`cache` 不是 `reload` / `no-store` / `only-if-cached`。命中后直接返回，不经过网络；未命中交给 WebKit，成功后再存。

`<script src>`、`<link>`、`<img>`、字体、`import()`、Worker 里的请求不经过页面脚本，WKWebView 的公开接口也拦不到它们，所以继续走 WebKit 自己的磁盘缓存。用户举的例子如果是打包出来的脚本块（例如 `https://chatgpt.com/cdn/assets/…/418851.f2475cf3c9.js`），属于这一类。先查响应头再下结论：

- `cache-control: public, max-age=31536000` 这类：在持久化的 Profile 存储里，WebKit 重新打开页面和刷新后都不会再请求。本机实测过（本地服务 + `WKWebsiteDataStore(forIdentifier:)`）。
- 会重新下载的只有：隐私窗口和临时页面用的 `.nonPersistent()` 存储、`no-store` 资源、从源重新载入、「清除浏览数据」勾选了缓存、换了新的 Profile 或隔离的 Space、站点换了新的文件名。

不要把这说成「已经解决某个网站重复下载」。登录后的页面没有验证过时，写明没有验证。

## 只改这一份名单

规则在 [BrowserState.staticResourceCacheRules](../../source/Sources/ArcReplicaCore/Domain/BrowserState.swift)，解析和最长前缀匹配在 [StaticResourceCacheRule](../../source/Sources/ArcReplicaCore/Domain/StaticResourceCacheRule.swift)。设置「资源缓存」通过 `store.change` 增删。不要再写第二份名单，也不要在脚本里按域名写例外。

用户给出地址时：

- 协议和主机小写，路径、查询按原样，区分大小写，去掉片段。`HTTPS://ChatGPT.COM/cdn/` 和 `https://chatgpt.com/cdn/` 是同一条；`/CDN/` 是另一条。
- 只收带主机的 http(s) 地址。`cdn/assets`、`file:///tmp/a` 不收。
- 没写路径就是主机根下的 `/`。
- 有效期单位是天，1–3650，默认 30。旧会话没有这个字段时取默认。
- 同时命中多条规则时用最长的前缀，有效期也取那一条。
- 同一前缀只存一次；`BrowserState.validate` 会拒绝重复和无效的规则。

标识是章节 `resourceCache`，控件是无障碍标签「缓存网址前缀」「缓存有效期天数」「添加缓存规则」，删除是「删除缓存规则」加该规则的前缀。

旧会话没有 `staticResourceCacheRules` 时当作没有规则，不要因此拒绝读取。重新继承 Arc 时保留本机这份规则，见 `ArcConfigurationPolicy.prepareImport`。

## 哪些页面用它

缓存由整个工作区共用一份：[StaticResourceCache](../../source/Sources/ArcReplicaKit/Engine/WebKit/StaticResourceCache.swift) 在 `BrowserStore` 上，所有 Profile、Space、隐私窗口和临时页面读同一个目录（`~/Library/Caches/<bundle>/StaticResourceCache`，上限 1 GiB，按最久未使用淘汰）。它和 Cookie、历史相互独立，「清除浏览数据」不清它。

- 新网页在 [WebController.makeWebView](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 里装上启动脚本和消息入口。临时页面的 `store` 参数是空，所以脚本从单独的 `cacheStore` 参数取；去掉它隐私窗口就不再命中。
- 规则变化走 `BrowserStore.applyStaticResourceCacheRules`，把新规则表送进已经打开的页面。脚本第二次执行时只换规则，不重复包装 `fetch`。
- 脚本放在页面世界、所有框架、文档开始时。它要排在已有的 `fetch` 补丁之后，让未命中的请求继续经过[请求头兼容](../arc-request-headers/SKILL.md)。
- 脚本只决定哪些请求来问缓存。是否命中规则、有效期、以及「只向同源页面提供」都在 Swift 的 `receive` 里再判一次，因为页面可以直接调用消息入口。

跨源页面读不到缓存内容，它的 `fetch` 仍然发到服务器，再由浏览器因为没有 CORS 头拦下响应。这是原有行为，不是回归。

消息入口用 `WKScriptMessageHandlerWithReply`，注册方法是 `addScriptMessageHandler(_:contentWorld:name:)`，回调类型是 `(Any?, String?) -> Void`，第二个参数是字符串不是 `Error`。回复只能是属性列表类型，正文用 base64 字符串传。

## 索引写入只有一条路

[StaticResourceStore](../../source/Sources/ArcReplicaCore/Persistence/StaticResourceStore.swift) 的索引和正文都只在 `ioQueue` 上写。`flush()` 用 `ioQueue.sync` 等前面的写入结束，再写一次。不要在别的线程直接写索引：`flush()` 会在后台写到一半时读到「已不脏」而跳过，退出时丢掉最后一批条目。这个竞态在 `A reopened store serves what the previous one saved` 里表现为间歇失败。退出路径在 `BrowserStore` 设置 `exitSnapshotSealed` 之后调用 `flush()`。

## 边界检查

- 模型与存储：[StaticCacheChecks.swift](../../source/Tests/ArcReplicaCoreTests/StaticCacheChecks.swift) 的 `runStaticCacheChecks`，入口 `make core-checks`。保留：规范化、无主机被拒、有效期范围、最长前缀、长得像的主机和查询里的文字不命中、JSON 往返、缺字段的旧规则取默认值、畸形规则被拒、重复前缀校验失败、过期即未命中并删除、失败/空/206 不存、重开后能读到、超出容量淘汰最久未使用、清空。
- 页面与设置：`python3 tools/validate_runtime.py --static-cache`（`make static-cache-checks`），实现是 `RuntimeUIRunner.checkStaticResourceCache` 和 `checkStaticCacheSettings`。夹具 `GapProbeServer` 的所有响应都是 `Cache-Control: no-store`，每个页面各用一次性存储，所以第二次请求不到达服务器只可能是这份缓存的作用。读 `analysis/static-cache-checks.json`，核对 `executable_sha256` 与当前构建一致。

设置页里打字之前要先 `NSApp.activate` 并等到 sheet 成为 key window，否则 `enterText` 拿不到焦点。读按钮状态要用 `IntegrationRunner.waitFor`，输入之后界面要到下一轮才重新渲染。测试里输入的地址只把协议和主机写成大写，路径保持小写，否则和期望的规则不相等。

改动触及页面加载时再跑完整运行时套件 `python3 tools/validate_runtime.py`。本机在无人值守时会有约 10 项依赖前台窗口的检查失败（像素采样、悬停、拖拽、Control-Tab、标签样式录入），其中两三项每次不一样。比较时用第一个功能提交之前的提交另建 worktree 构建基线，跑两次，不要拿中途的提交当「改动前」。

这些检查只用回环服务，不访问公网。用户说不要编译或打包时，改完规则、脚本和设置就停，并写明没有运行页面检查。
