# 离线接管与完成度

服务或 `/Applications/Arc.app` 消失后，复用现有来源定位、归档和导入链。不要另写解析器，也不要把「导入成功」写成「网站仍认登录态」或「默认内核已切换」。

实现入口仍在[配置继承](configuration.md#来源定位与离线归档)和[原生运行时](native-runtime.md)。本页只记录验收边界和容易读错的报告。

## 已接入的行为

- 来源顺序：`ARC_REPLICA_ARC_SOURCE` → 实时 `~/Library/Application Support/Arc` → `~/Library/Application Support/ArcReplica/OriginalArcSupport`。
- 首次正常启动的补齐判据是 `BrowserState.arcImportHasOfflineData`：已有归档时间，且历史、登录、Cookie、扩展、图标、Boost 任一项实际导入（`ArcImportMetadata` 的 `importedIcons`、`importedBoosts` 也计入）。只写了 `offlineArchiveAt`、各阶段都跳过或抛错时，下次仍会重试。
- 设置「同步 → 离线数据 → 复用原版 Arc 的浏览器 Cookie」即 `BrowserState.reusesArcCookies`（读取用 `arcCookiesReused`，缺省视为开启）。关闭后补齐与首次接管都跳过 Cookie 阶段，历史、密码、图标、扩展照常导入；已复用的 Cookie 不删除，按钮标题与说明同步去掉 Cookie。修改入口沿用 [BrowserState.swift](configuration.md#复用入口)。
- `arc://` 一律本地处理，不再退回搜索。专用页和未知地址的占位见[内部地址与原生框架](configuration.md#内部地址与原生框架)。地址栏、新窗口和实验原生 `permits` 都认 `arc` scheme。占位页不是原服务端页面。
- 实验原生内核按 `ARC_CORE_FRAMEWORK` → 私有副本 → 包内 `Contents/Frameworks/ArcCore.framework` → `/Applications/Arc.app` 查找。`make native-framework` 把已验证版本留到 `~/Library/Application Support/ArcReplica/Native/ArcCore.framework`，也接受 `ARC_REPLICA_FRAMEWORK` 指向的交付包副本。`make build` 用 `source_framework()` 按同一顺序解析后复制进包，并先对框架做 ad-hoc 签名。

## 报告文件名

| 检查 | 命令 | 报告 |
| --- | --- | --- |
| 领域模型与内部地址映射 | `make core-checks` | `analysis/core-checks.json` |
| 真实配置的离线导入 | `make offline-checks` | `analysis/arc-offline-import-checks.json` |
| 包外副本 | `make relocation-check` | `analysis/relocated-app-checks.json` |
| 实验原生工作区 | `make native-ui-checks` | `analysis/native-ui-checks.json` |

没有 `analysis/relocation-checks.json`。读这个路径得到的 `FileNotFoundError` 不能当成迁移检查失败。离线导入报告的通过数在 `checks` 里，顶层用 `failed`，不要假设有 `passed`。

## 不能混报

- 重建后必须核对报告里的可执行文件 SHA。`native-ui-checks` 的临时宿主会重签，用 `source_executable_sha256` 对来源程序，用 `executable_sha256` 对实际宿主；两者不同是预期，不是失败。
- 旧报告 SHA 与当前 `source/.build/Arc Replica.app` 不一致时，不能把该报告算作当前包已验收。
- 本机 Boost 目录可以为空。合成 LevelDB 夹具通过只证明解码路径，不证明这台机器有真实 Boost。
- 登录项和 Cookie 解密导入成功，不证明远端网站仍接受这些会话。
- 默认启动仍是 WebKit。包内有 ArcCore 只让实验原生入口在原应用移除后仍能找到框架，不是日常浏览内核切换。
- 为验证而临时移走 `/Applications/Arc.app` 后必须恢复。私有副本存在不能代替恢复原应用。

## 尚未闭合时按同类处理

上文和[配置继承](configuration.md)、[本地扩展](web-extensions.md)里已经接上的行为不要重做：扩展启停、全部 `arc://` 本地打开、LevelDB 键值对和 Boost 键过滤都走现有入口。收口剩下的缺口时沿这些入口扩展，不要另写解析器，也不要为了文档去编译或打包。

### 拷到的内容仍可能不等于原版行为

扩展启停已经读 `Secure Preferences`，见[本地扩展](web-extensions.md)。Cookie 只在有 `expires_utc` 时写入 `HTTPCookie` 的 expires；早已过期的行被 `ArcChromiumReader.cookieRead` 丢弃并计数，报告里出现「已跳过 N 条早已过期的 Cookie」。

同一类：目录已经在私有副本里，不代表过期、权限或站点策略已经还原。不要为了这一类再写一套 Chromium 偏好解析器。

### 没有原应用的机器

`make native-framework`（`keep_private_copy`）把 ArcCore 留到 `~/Library/Application Support/ArcReplica/Native/ArcCore.framework`。来源按 `ARC_REPLICA_FRAMEWORK` 覆盖 → 已有私有副本 → `/Applications/Arc.app` 解析，所以交付包附带的框架副本也能当来源；三者皆无时直接失败并提示设置 `ARC_REPLICA_FRAMEWORK`。`make build` 用 `source_framework()` 按覆盖 → 私有副本 → 包内已暂存副本 → 原 Arc 的顺序解析后放进包；没有则打印未放入并继续，WebKit 应用仍能编出，实验原生入口没有框架。

同一类：`ARC_CORE_FRAMEWORK` 只给实验宿主运行时查找；构建期用的是 `ARC_REPLICA_FRAMEWORK` 和上述解析顺序。`prepare_framework` 在暂存副本与解析出的来源版本不一致时替换旧副本（解析时排除目标自身，避免删掉自己的来源）。不要把框架放进源码。`.tools` 里的 probe 仍走[原生运行时](native-runtime.md)写的安装包路径，私有副本不能代替那一条。

### 只有夹具、没有真实样本

Boost 的块布局、键过滤和 `BoostsImageCache` 图标匹配见[配置继承](configuration.md#私有数据的补齐)。合成 LevelDB 通过只证明解码；本机可以没有任何键里带 `boost` 的行，`BoostsImageCache` 也可以是空目录。图标和 Boost 已计入 `hasOfflineData`，但真实机器上的匹配路径仍只有空目录证明。

同一类：夹具通过不能写成这台机器已有该数据。导入链没有读到的旁路文件保持原样，不要发明字段。

### 失败和进度的展示

设置页「离线数据」已显示：各阶段计数（历史、密码、Cookie、图标、扩展、Boost 任一 > 0 时汇总一行）、带 `待重试：` 前缀的橙色条目加「退出原 Arc 后再执行一次即可」、普通说明 `offlineNotes`、以及补齐期间的当前阶段进度（`store.offlineImportStage`，导入中按钮禁用）。工作区底部在补齐时也显示同一阶段的悬浮进度。`runOfflineImport` 把 `ArcOfflineGap.note` 标记的拒绝写入会话的 `offlineCopyPending` / `offlineSkipped` 并 `scheduleSave`，一扫而过的提示条不再是唯一证据；`--offline-import-test` 摘要带 `retryPending` 和 `persistedRetryPending`（保存后重读核对）。摘要还带开关的界面核对：`cookieSwitchInSettings`（真实设置页里可见、默认开、可来回切换）、`cookieButtonDropsCookie` 与 `offlineImportTitles`（关闭后「补齐」按钮不再写 Cookie）、`persistedCookieReuse`。

验收若只失败一次（隔离钥匙串时序、夹具端口竞争），先重跑同一命令；没有稳定复现前，不要改 runner。

不要做：把默认内核改成 ArcCore，把框架提交进仓库，或为还没读到的格式新写解析器。
