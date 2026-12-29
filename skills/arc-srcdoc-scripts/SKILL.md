---
name: arc-srcdoc-scripts
description: >
  在 arc-replica 排查结账或订阅脚本被内容安全策略拒绝。
  控制台是 about:srcdoc 上 Refused to execute a script，或页面自己插入的
  Stripe.js 等脚本报 Failed to load，而策略里有 strict-dynamic。
  只扩展现有的 nonce 传递，不放宽内容安全策略，不按域名列例外。
---

# 内容安全策略里丢掉的 nonce

项目根目录是本文件所在目录的 `../..`。分块超时仍看 [动态分块加载失败](../arc-chunk-load/SKILL.md)。打开页面后进程退出仍看 [离开前台后的网页与 GPU](../arc-background-activity/SKILL.md)。本文件只处理「页面自己的 nonce 策略本来允许这份脚本，WebKit 却没把 nonce 带到它身上」。

## 先分清是哪一种

两种都走下面同一段页面世界脚本。举一反三覆盖所有站点。不要为某一个主机再写一份例外，也不要把主机加进策略。

- 控制台是 `Refused to execute a script because its hash, its nonce, or 'unsafe-inline' does not appear in the script-src directive`，位置是 `about:srcdoc:0`。`about:srcdoc` 继承父文档的 nonce 策略。WebKit 解析这段 HTML 时会丢掉脚本上的 nonce，于是本来允许的内联脚本不执行。结账、支付框和其它由父页面写进 `srcdoc` 的框架都会停在自己的等待状态。
- 策略是 nonce 加 `'strict-dynamic'`。受信任的脚本可以再加载下一份，但 WebKit 不会把这份信任带到微任务里。支付库在 `Promise.then` 里 `document.createElement('script')`，不复制本页 nonce，脚本就被拒绝。加载器只报 `Failed to load Stripe.js` 这一类消息，控制台不一定先打出 `Refused to load`。`frame-src` 里已经允许的主机不会因此变成 `script-src`。

下面这些不是这一类，不要为此改拦截规则或放宽策略：

- 只报告、不拦截的 Worker 策略，而且没有 `report-to`。这条策略本身不生效。
- `Viewport argument key "interactive-widget" not recognized`。那是 WebKit 不认识视口参数，忽略即可。
- 预加载了却在几秒内没被用到的样式、JSON 或脚本。那是站点多加的提示，不是脚本被拒绝。
- 站点自己的 CSP 上报地址返回 405。见 [请求头非 Latin-1](../arc-request-headers/SKILL.md)。
- `srcdoc` 里的脚本本来就没有本页 nonce。那种脚本必须继续被拒绝。不要给所有内联脚本补上父页面的 nonce。
- 策略没有 `'strict-dynamic'`。不要给这种页面的动态脚本抄 nonce。

## 只扩展这一处脚本

沿用 [WebController](../../source/Sources/ArcReplicaKit/Engine/WebKit/WebController.swift) 里已有的页面世界脚本。它同时做两件事，不要再写一份，不要按域名开关，不要改内容安全策略的响应头。

`srcdoc`：挂钩 `HTMLIFrameElement.srcdoc` 和 `setAttribute('srcdoc')`。写入时取出「已经带有本文件某个 `script.nonce`」的可执行脚本，等框架加载后再用同一个 nonce 插回去。

- `nonce` 必须对得上设置 `srcdoc` 的那份文档。对不上就留在原文里，交给原来的策略。
- 保留 `type`、`src` 和其它属性。`type` 不是空、JavaScript 或 `module` 的脚本不要拿出来执行。
- `sandbox` 里没有 `allow-scripts` 或 `allow-same-origin` 时不要改写，避免把脚本从拿不回来的框架里删掉。

动态脚本：只在这份文档已经选择 `'strict-dynamic'`、并且已经有 nonce 时，给随后用脚本创建并插入的 `<script>` 抄上那个 nonce。

- 主文档的强制 `Content-Security-Policy` 含 `'strict-dynamic'` 时，`didCommit` 通知这段脚本。`<meta http-equiv="Content-Security-Policy">` 里写了同样标记的，脚本自己也能看见。报告专用的策略不算。
- 抄 nonce 的入口是 `createElement('script')`、`appendChild` 和 `insertBefore`。不要新造 nonce，也不要改解析器直接写下的标签。
- 已经被策略拒绝的外链脚本，用同一 nonce 换一份标签再请求一次。内联违规不要补 nonce。

## 检查

`srcdoc` 夹具是 [tools/validate.py](../../tools/validate.py) 的 `/srcdoc-nonce`，断言在 [IntegrationRunner](../../source/Sources/ArcReplicaKit/Diagnostics/IntegrationRunner.swift)：父页面 `script-src 'nonce-srcdoc-nonce'` 下，`srcdoc` 里同 nonce 的脚本仍能把标题写成 `srcdoc-ran`。动态脚本用一份带 nonce 和 `'strict-dynamic'`、且 `script-src` 不含目标主机的夹具页，确认页面创建的脚本能运行。

用户说不要编译或打包时，改完这一处脚本就停。否则用上面的检查。不要用已登录的真实结账页或订阅页代替夹具，也不要把未打包的源码说成正在运行的应用已经生效。
