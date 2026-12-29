---
name: arc-tab-switch-mask
description: >
  在 arc-replica 排查切换标签、Space、打开或关闭页面后，当前页下半截被一块空蒙层挡住，
  或停放中的预加载网页盖住正在看的页面。用户提到切标签蒙层、下半截空白、主题色挡住原页面、
  停放页被拉回可见区域时使用。只扩展现有的停放、宿主挂载和解除隐藏后的钉页，
  不按网址列例外，不另做一层遮罩。源码写上或只量到第一页的视口，都不等于切页后的画面已经修好。
---

# 切页后下半截被蒙层挡住

项目根目录是本文件所在目录的 `../..`。切页慢、首字进了上一页，仍看 [侧栏切换标签与首字归属](../arc-replica-development/references/runtime-and-performance.md#侧栏切换标签与首字归属)。收藏格上盖着一整块预加载网页，仍看 [启动后加载打了 Tag 的网站](../arc-replica-development/references/runtime-and-performance.md#启动后加载打了-tag-的网站)。本文件只处理「人已经切到这一页，页面下半截却不是这一页」。

## 先分清是不是这一类

上半截还是原来的网页，下半截是一块浅色空矩形，或整页被另一块仍挂在窗口里的网页盖住。截图里的红框只用来指出区域，不要把框的线宽算进页面。

举一反三，下面都走同一套，不要为某一次切标签或某一个站点再写分支：

- 单页窗口里换成另一个 Today、Pinned 或 Favorite。
- 切 Space、打开、关闭、归档和从归档恢复。这些都进已经在屏幕上的 `WebPageHost`。
- 打了 Tag、停在内容视图上的预加载页。
- 页面曾经隐藏或停在窗口外，再次显示时图层还留着旧高度。
- 分屏里只处理当前窗格。另一窗格里的页不要停放。

下面这些不是这一类：

- 收藏格被一块带滚动条的网页压住。那是预加载还停在窗口原点。
- 地址栏和网页之间一条主题色空带。那是工具栏槽高度。
- 四边滚不到。那是标题栏内边距，见 [页面边缘被裁切](../arc-replica-development/references/webkit-navigation.md#页面边缘被裁切)。
- 切页慢，或切回去的首字进了上一页。
- 切走后再选回来，页面重新发请求。见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。

## 只扩展现有的停放和钉页

网页自己的层不吃兄弟顺序、透明度和祖先裁切。只把视图排到后面，盖不住它。

- 停放只走 [PageSurfaceView.beginBackgroundLoad](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)。矩形在窗口外，并保持非空尺寸。`frame` 挡不住宿主布局：它写的是 `setFrameSize` 和 `setFrameOrigin`。这两处也要回到同一块窗外矩形，不能只改 `frame`。
- [WebPageHost.display](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) 在挂上新页之前，先把宿主里的其他页停放到窗口内容视图上，不要 `removeFromSuperview`。访问时钟内卸出窗口会让切回来重新加载，见 [切回已打开的标签](../arc-tab-return-reload/SKILL.md)。内容视图上没进任何 `WebPageHost` 的页，每次显示都再停放一次。已经停放的子页，`pinHostedPages` 不要拉成当前宿主的满幅。宽或高为 0 的布局矩形不要写进去，否则网页会被收成 0，下一次又只剩一条。
- 隐藏期间改过的 `frame` 不会画进图层。解除隐藏之后用 `pinWebViewToSurface` 再钉一次满宿主，并预约边距修正。预加载结束、解冻、刚挂进宿主都走这一处。不要在隐藏时做边距修正。
- 页面列用现有的 `BrowserPane` 撑满工具栏下的剩余高度。不要再加一块底色视图当蒙层，也不要按域名关掉停放。

## 检查

用户说不要编译或打包时，改完停放和钉页就停，并写明没有切页画面。否则按 [源码安装](../arc-replica-development/references/source-installation.md) 装到本机再测。不要用已登录的真实页面代替夹具。

夹具用临时 `ARC_REPLICA_STATE` 和本机回环页面：两个整页纯色的 Today 标签，再加一个打了 Tag 的第三页。直接启动安装包里的可执行文件，环境变量才会进进程；`open` 不会把这个变量带进去。

先分清三层，缺哪层就不要写「彻底修好」：

- **源码。** 停放、`setFrameSize` / `setFrameOrigin`、解除隐藏后钉页、页面列撑满，都在当前工作树里。未提交的调用不要说成已经提交。
- **正在运行的进程。** 可执行文件路径在 `/Applications/Arc Replica.app` 内，SHA-256 与这次构建包一致。旧 PID 仍是替换前的进程时，画面还是旧的。
- **切过标签的画面。** 切到另一页再切回来，下半截仍是该页的颜色，不是一块与页面无关的浅色矩形。Tag 页的视口停在停放尺寸，不能变成当前内容区的大小。

只有第一页报了满幅视口、Tag 页报了停放尺寸，说明还没切页。页面里的 `innerHeight` 也看不见盖在网页上面的原生层。辅助功能被拒绝（System Events `-1728`）或 `screencapture` 无法截窗口时，写明切页画面没做成，不要把第一次布局的视口说成蒙层已经消失。
