---
name: arc-request-headers
description: >
  在 arc-replica 排查页面外壳已画出、接口却失败的问题。
  用户提到语雀白屏、网络拥挤、请求头里的中文、x-login、Type error、
  通用 400 页面、Can't find variable: __、CSP report 405 时使用。
  只扩展现有的头值兼容脚本，不按域名列例外，不改 Cookie 或登录。
---

# 请求头里的非 Latin-1 字符和非法字节

项目根目录是本文件所在目录的 `../..`。白屏、重定向和页面裁切仍看 [WebKit 网页加载排障](../arc-replica-development/references/webkit-navigation.md)。本文件只处理「页面自己设置的头值让请求发不出去，或发出去就被网关当成非法请求」。

## 先分清是不是这一类

外壳、侧栏或服务端嵌进页面的数据已经画出来，随后的 `fetch` / `XMLHttpRequest` 失败。同一地址、同一方法，头值只有可打印 ASCII、HTAB，或原本合法的 Latin-1（`U+0080`–`U+00FF`）时，应得到普通 HTTP 状态。未登录时语雀的 `/api/collab/info` 就是 JSON，而不是下面这页 HTML。

两类失败都走同一处脚本：

- 码点大于 `U+00FF` 的头值会在发出前被拒绝。WebKit 的消息是 `Type error`。Chrome 拒绝同一限制，消息是 `String contains non ISO-8859-1 code point.`。语雀把账号放进 `x-login` 就是这条路径。举一反三覆盖所有站点、所有自定义头名：中文用户名、中文文件名、埋点 token 都算。
- 请求已经发出，状态是 400，正文是网关的通用错误页：`<title>400 Bad Request</title>`、`bgcolor="white"`、`<center>` 里是一个心形或服务器记号。站点若发现错误文本里有 `<html>`、`<h1>50` 或 `<!DOCTYPE html>`，会把它显示成「网络拥挤，请稍后再试」。这不是拥塞，也不是应用返回的 JSON。触发这页的是头值里的非法字节：NUL、除 HTAB（`U+0009`）以外的 C0 控制字符，以及 DEL（`U+007F`）。`U+0080`–`U+00FF` 不会触发这页。

主文档能打开、只有随后的接口 400，说明导航本身没带这些自定义头。页面常把 Cookie 里的百分号序列解码后再放进 `x-login` 或 `x-csrf-token`。外壳已经画出来时，不要去清 Cookie 或改登录：浏览器附带的 `Cookie` 头已被接受，坏的是页面脚本另设的头值。

下面这些不是正文空白的原因，不要为此改拦截规则、用户代理或登录：

- 站点自己的 CSP 上报地址返回 405。
- 页面向统计用的跨源框架读数据，被同源策略拦住。
- `Can't find variable: __`。那是失败回调把翻译函数当成自由全局变量调用。请求不再被头值拒绝后，这条才不会先炸出来。不要预先安装 `window.__`：页面模块会在初始化时记下当时的 `window.__`，占位函数会盖住站点自己的翻译。

## 只扩展这一处脚本

沿用 [WebController.headerValueCompatibility](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift)。它在文档开始、页面世界、所有框架注入，并且排在其他用户脚本之前。页面的 `fetch`、`Request`、`Headers` 和 `XMLHttpRequest.setRequestHeader` 都走它。

- 只把含有大于 `U+00FF` 的头值整段按 UTF-8 放进 WebKit 已经接受的字节范围，让按 UTF-8 解读头值的服务端仍能读回原文。
- 所有头值都丢掉 HTTP 字段里不合法的字节：NUL、除 HTAB 以外的 C0 控制字符，以及 DEL。换行也必须丢掉，避免把头值拆成另一条头。只含这些字节以外的 ASCII 或 Latin-1 时，不要整段再编码。
- 重写结果按块拼，不要逐字符 `+=`。很长的头值会把网页进程主线程占死，进程被杀掉后整页停在「网页进程已停止」，而不只是这一条请求失败。
- 其余 ASCII，以及 `U+0080`–`U+00FF`，保持原样。不要改成百分号编码。
- 头名不改。非字符串的头值交给原来的实现。
- 脚本待在页面世界。放进 `defaultClient` 碰不到页面自己的 `fetch`。下载用的隐藏 `WKWebView` 不要加这份脚本。
- 不要新建第二份用户脚本，不要按域名名单开关，不要改 Cookie、登录续期或内容拦截。

用户说不要编译或打包时，改完这一处脚本就停。否则用临时 `WKWebView` 核对：可打印 ASCII、HTAB 与 `U+0080`–`U+00FF` 仍按原样通过；大于 `U+00FF` 的头值不再抛 `Type error`，发出后能得到 HTTP 状态，并且按 UTF-8 能读回原文；含 DEL 或其他 C0 控制字符的头值去掉这些字节后得到 HTTP 状态，而不是那页通用 400。不要用已登录的真实页面代替这几类，也不要把未打包的源码说成正在运行的应用已经生效。
