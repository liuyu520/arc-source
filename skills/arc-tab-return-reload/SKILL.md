---
name: arc-tab-return-reload
description: >
  在 arc-replica 排查切走标签、过一会儿再切回来时页面又要重新加载。
  用户说切走再回来要刷新、刚离开的页面要多留一会儿、更旧的页面该早点歇、
  内存或发热吃紧时不要还按空闲机器的时长硬等时使用。
  只扩展现有的访问时钟、停放、就地挂起和重新显示后的钉页。
  不在代码里按域名或标签种类写死例外，也不要把没点名的文档永远留在内存里。
  要一直留下的地址见「一直保持打开」。
  源码写上不等于正在运行的进程切回去已经不用加载。
---

# 切走再回来：刚离开的页面留得更久

项目根目录是本文件所在目录的 `../..`。下半截被空蒙层挡住，见 [切页蒙层](../arc-tab-switch-mask/SKILL.md)。切页慢或首字进了上一页，见 [侧栏切换标签与首字归属](../arc-replica-development/references/runtime-and-performance.md#侧栏切换标签与首字归属)。离开前台后的 CPU 见 [离开前台后的网页与 GPU](../arc-background-activity/SKILL.md)。本文件只规定文档能留多久。

## 不要一刀切

切走就挂起、切走就隐藏、或者所有页面永远不挂起，都是错的。按上次访问分成三段，切标签、切 Space、离开前台、窗口最小化或被挡住都用这一条，不要按 Today、Pinned、Favorite、Tag 或域名各写一份。

设置里点名的网站地址不看这只时钟。怎样增减、和哪些路径必须一起认，见 [一直保持打开](../arc-resident-websites/SKILL.md)。不要在这里再写一份名单或比较规则。

## 一条会缩短的时钟

三段动作不变，时长不固定。预算在 [PageActivityPolicy.budget](../../source/Sources/ArcReplicaCore/Domain/PageActivityPolicy.swift)，排名由 `PageVisitIndex` 统一计算。切标签、切 Space、离开前台、窗口最小化或被挡住都走这里。不要按 Today、Pinned、Favorite、Tag 或域名再写一档。写进「一直保持打开」的地址不看这只时钟，规则不在本文件重复。

`lastUsedAt` 只在人还看着的时候更新。离开前台的那一下把正在显示的标签记成刚才访问过。应用不在前台时不要再刷新。后台标题和 URL 变更沿用 `BrowserSession.updatePageInfo` 传入原访问时间，避免预加载把旧页推到队首。

人正在看的页面不看这只时钟。正在出声、采集、画中画，以及导航还没被接受、当前窗格的宿主还没挂上时，也不要藏、不要挂起。

默认时长且系统压力正常时，访问排名为 0 的页面保持活动十五分钟，其后挂起，满一小时才隐藏。0 是当前没在看的页面里最近的那一页；若前一页是在二十秒内一起看过的，也算 0。更早的页面不共用这一档：离开顺序第 1 是七分半活动、四十分钟后隐藏，第 2 是三分四十五秒活动、二十五分钟后隐藏，第 3 以及更早是两分钟活动、十五分钟后隐藏。数字以 `budget` 为准，不要再写成每页都等满十五分钟和一小时。

内存警告或发热到 serious，每档再减半，活动最短三十秒，隐藏最短五分钟。内存或发热到 critical 时，只有 rank 0 还留三十秒活动和五分钟文档；其余页面马上挂起，一分钟后隐藏。启动时读一次当前发热，之后和内存压力一起更新。压力过去后按当时的时钟恢复，不要把缩短记成永久状态。

每一档里的动作仍是这三步，不要并行，也不要跳步：

- **活动窗口内。** 不挂起，不跑脚本，不暂停动画，不隐藏。
- **活动窗口过了、隐藏窗口未到。** 先跑渲染保持脚本，等回调再暂停动画，然后再 `_suspendPage:`。不要隐藏。再选中时 `_resumePage:`，不要 `load`。两秒没有回调就进入下一步。
- **隐藏窗口过了。** 先解冻再隐藏，让 WebKit 按非活跃进程回收。进程已经没了，再选中才 `load` 一次。

系统没有 `_suspendPage:` / `_resumePage:` 时，中间这一段只保留脚本和暂停动画。不要为此提前隐藏。

[BrowserStore](../../source/Sources/ArcReplicaKit/State/BrowserStore.swift) 缓存 `PageVisitIndex`。批量判断复用 `pageVisits`，逐页读取走 `visitBudget(for:)`，回收将同一个索引传给 `retainedTabIDs`。循环调用 `unattendedRank` 会为每页重新排序。标签身份、访问时间、前台窗格或窗口可见性变化时刷新索引。压力与 `pageActivityTiming` 只影响预算。

`requestVisitScan` 合并同一轮变化，`scanVisits` 按 `trackedVisitAge` 和 `timeUntilNextStage` 只预约最近一次边界。到期后重算活动状态并在过期时触发 `trimControllers`。测试可缩短会话时长，在无额外编辑时观察先休眠再回收，见[无头验收](../arc-background-activity/SKILL.md#检查)。

停放仍走 [PageSurfaceView.beginBackgroundLoad](../../source/Sources/ArcReplicaKit/Engine/WebKit/PageSurface.swift)。[WebPageHost.display](../../source/Sources/ArcReplicaKit/Features/Browser/BrowserPane.swift) 把页面留在窗口内容视图上，不要 `removeFromSuperview`。重新放进宿主时 `pinWebViewToSurface(force:)`，停放期间的图层尺寸不能留在屏幕上。

## 不是这一类

- 下半截是一块空蒙层，或停放页盖住当前页。页面并没有重新请求。
- 切页慢，或切回去的首字进了上一页。
- 点了「重新载入」、分块失败，或接口 400。

## 检查

断言在 [PresentationChecks.swift](../../source/Tests/ArcReplicaCoreTests/PresentationChecks.swift) 的 `checkPageActivityPolicy` 和 `checkVisitRank`。暖预算为 0 时，页面留到它自己的隐藏窗口，不是一律一小时。名单的边界在 [一直保持打开](../arc-resident-websites/SKILL.md) 的 `checkResidentWebsites`，不在这里重写。用户说不要编译或打包时，改完预算、排队和钉页就停，并写明没有切页。否则 `make core-checks`。

夹具用临时 `ARC_REPLICA_STATE` 和本机回环页面。刚离开的页面在活动窗口内切回来，首次加载标记还在，而且没有挂起。更旧的页面可以更早挂起。不要用已登录的真实页面代替夹具。

先分清三层，缺哪层就不要写「已经不用加载」：

- **源码。** 刚离开的页面用满活动窗口，更旧的页面和吃紧的机器用更短的窗口，三段动作仍是活动、先脚本再挂起、然后隐藏。写进「一直保持打开」的地址不走这三段。未提交的调用不要说成已经提交。
- **正在运行的进程。** 可执行文件在 `/Applications/Arc Replica.app` 内，SHA-256 与这次构建包一致。旧 PID 仍是替换前的进程时，切回去还是旧行为。
- **切走再切回。** 刚离开的那一页，在它自己的活动窗口内标记还在。更旧的页面可以更早挂起。只有模型断言通过，不能写成这一层已经做了。
