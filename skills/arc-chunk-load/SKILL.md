---
name: arc-chunk-load
description: >
  在 arc-replica 排查点击页面按钮后出现未处理的 ChunkLoadError，或动态 import() 失败。
  用户提到 Loading chunk failed、timeout、missing、Loading CSS chunk、
  Failed to fetch dynamically imported module、Importing a module script failed 时使用。
  只扩展现有的失败标记和从源站重新载入，不按域名列例外，不吞掉这次拒绝，不自动刷新。
---

# 动态分块没有元素 error

项目根目录是本文件所在目录的 `../..`。白屏、重定向和进度条卡住仍看 [WebKit 网页加载排障](../arc-replica-development/references/webkit-navigation.md)。本文件只处理「文档已经能跑脚本，随后一次动态依赖没有完成，控制台是未处理的 Promise 拒绝」。

## 先分清是不是这一类

页面上的按钮、路由或支付组件要再拉一块脚本。控制台是 `Unhandled Promise Rejection`，原因属于下面任一形状：

- `ChunkLoadError`，消息里是 `Loading chunk … failed` 或 `Loading CSS chunk … failed`。括号里的 `timeout` 表示脚本既没有 `load` 也没有 `error`（webpack 在 `chunkLoadTimeout` 后自己删掉标签）。`error` 是元素加载失败。`missing` 是返回了 200 但里面不是这块分块。
- 动态 `import()` 的 `Failed to fetch dynamically imported module`、`error loading dynamically imported module` 或 `Importing a module script failed`。

举一反三覆盖所有站点、所有分块地址。支付脚本、路由拆包和字体以外的样式分块都算。不要为某一个主机再写一份例外，也不要把这个地址加进内容拦截的放行名单。

下面这些不是这一类，不要为此改失败标记：

- 请求还没发出去就报 `Type error`，或已经发出但正文是网关的通用 400 页面（站点可能显示成「网络拥挤」）。那是头值，见 [请求头非 Latin-1](../arc-request-headers/SKILL.md)。
- `Failed to load Stripe.js` 这一类，是 `'strict-dynamic'` 下动态脚本没有带上 nonce。见 [内容安全策略里丢掉的 nonce](../arc-srcdoc-scripts/SKILL.md)。不要把它写成新的分块消息，也不要为主机开例外。
- 站点自己的 CSP 上报地址返回 405。
- 只是嫌某段前缀的资源每次都重新下载太慢。那是缓存，见[按网址前缀缓存静态资源](../arc-static-resource-cache/SKILL.md)；不要为此改失败标记或给主机开例外。
- 普通图片、追踪像素或广告框架上的元素 `error`。主框架以外的这类 `error` 不要把整页标成需要从源站重载。
- 任何一条未处理拒绝。匹配条件只限上面的名字和消息，不要放宽成所有 `TypeError` 或所有带 “timeout” 的字符串。

这次拒绝仍然会打进控制台。那一包确实没有在时限内成为可用模块。不要 `preventDefault` 把日志藏掉，也不要在拒绝回调里直接 `reload`。

## 只扩展这一处标记

沿用 [WebController](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 里已有的 `needsOriginReload`。站点自己的 `location.reload()` 和工具栏的重新载入在下一次 HTTP(S) GET 时改走 `reload(fromOrigin:)`。提交导航或拆离视图时清掉标记。不要再写第二条刷新路径。

失败要能送到这个标记，只能扩展现有的两段脚本和一个处理函数：

- `chunkLoadFailureSignal` 待在页面世界、文档开始、所有框架。Promise 拒绝留在抛出它的那个世界，放进 `defaultClient` 听不到。只在命中上面的形状时向 `arcResourceFailed` 发消息。往返缓存恢复时，这份文档已经失败过才再报一次。
- `resourceFailureObserver` 留在 `defaultClient`。它只处理可信的元素 `error`：带 `src` 的脚本、样式表、`modulepreload`，以及 `as` 为 `script` 或 `style` 的 `preload`。主框架以外的元素 `error` 仍然忽略。
- `arcResourceFailed` 在页面世界和 `defaultClient` 各登记一次，同名可以。`receive` 接受这个网页视图里任意框架的这一条消息，并只把 `needsOriginReload` 设为真。凭据消息仍然只收主框架。

下载用的隐藏 `WKWebView` 走 `WebKitBrowserEngine.configuration`，不要加这两段脚本。

新的打包器若只是换了同一类消息，改 `chunkFailed` 的判断，并在现有夹具旁加一种情形。不要新建用户脚本，不要按域名开关。

## 检查

夹具仍是 [tools/validate.py](../../tools/validate.py) 的 `/asset-reload/` 和 [IntegrationRunner.checkAssetReloads](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)。`chunk` 这一路没有元素 `error`，只拒绝一次 `ChunkLoadError`（`timeout`）。点页面上的重试后应载入当前模块，网址、片段和会话还在。`healthy` 的普通刷新必须仍可复用缓存。缺文件的 `missing` 重载后仍是失败，不要为了消掉控制台去自动刷新。

用户说不要编译或打包时，改完脚本和夹具就停。否则用这条集成检查核对 `chunk` 与原有的页面按钮、工具栏、强制刷新和健康缓存。不要用已登录的真实页面代替夹具，也不要把未打包的源码说成正在运行的应用已经生效。
