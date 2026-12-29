# 原版 Arc 外部链接去重与自动化授权

适用于“不改原版 Arc 签名”“打开网址前查找已有标签”“点击外部链接复用 Arc 标签”和 `Arc Link Router` 的安装、授权、默认浏览器接管及排障。先确认目标是 `/Applications/Arc.app`，不要把此需求加到 Arc Replica 的 WebKit 标签模型中。

原版 Arc 内部 `⌘T → 粘贴网址 → 回车` 不经过此链路，另读 [原版搜索框去重](original-arc-command-bar.md)。设置默认浏览器、显式投递 URL 和内部搜索框验收必须分别报告。

## 复用入口与能力边界

- [arc_open_url.py](../../../tools/arc_open_url.py)：共享 AppleScript `SCRIPT` 及命令行入口，先查询，再选择已有标签或创建标签。普通模式查找最前面的普通窗口所暴露的标签；`--all-spaces` 扩展到所有普通窗口及 Space，可能跨 Profile/账号。跳过隐私窗口，不保证 Arc 暴露列表等于严格的 Profile 边界。
- [arc_link_router.swift](../../../tools/arc_link_router.swift)：独立 AppKit 中转应用，接收系统 HTTP/HTTPS URL 事件，执行打包的共享脚本。当前固定使用 `window` 范围，不支持通过命令行开启跨 Space 路由。
- [install_arc_link_router.py](../../../tools/install_arc_link_router.py)：编译、ad-hoc 签名、安装并注册 `/Applications/Arc Link Router.app`。仅安装，不改变默认浏览器；目标已存在会拒绝覆盖。升级前备份应用，检查运行进程，使用完整构建产物替换并重新校验签名，不删除现有安全检查来强行安装。
- 安装器将 `SCRIPT` 复制为应用资源。修改 Python 脚本不会自动更新已安装应用，需重新构建交付。
- 默认浏览器中转只覆盖经系统默认处理程序投递的链接，不拦截 Arc 内点击、地址栏输入或明确指定其他浏览器的操作。不要声称全局拦截任意导航。
- 现有匹配按 URL 文本区分大小写，保留路径、查询参数和 fragment，仅补齐空根路径 `/`，不自动合并同域页面、重定向前后地址或追踪参数差异。
- 命中只选择并激活，不刷新、不关闭已有标签；失败不回退为盲目新建。保留命令行入口的参数校验与调用锁。

```bash
python3 tools/arc_open_url.py 'https://example.com/'
python3 tools/arc_open_url.py --all-spaces 'https://example.com/'
# 仅首次安装；应用存在时不要直接重复执行期待自动升级
python3 tools/install_arc_link_router.py
"/Applications/Arc Link Router.app/Contents/MacOS/ArcLinkRouter" --status
```

## Arc AppleScript 的已观察兼容性陷阱

以本机 `/Applications/Arc.app/Contents/Resources/Arc.sdef` 和实际调用结果为准；字典声明不等于可用。

- 本次样本中窗口、Space、标签按索引枚举可用。直接解引用 `active space` 或 `make new tab` 返回对象曾触发 `-1700`，但读取部分对象 ID 可用，不应笼统判定所有 ID 接口失效。
- 写入窗口 `index`、`minimized` 曾触发 `-10000`；不能在创建标签后无条件执行这些写入，再把整次操作当成未创建。
- 新标签未必位于标签列表末尾，不能用 `select last tab` 代替选择刚创建的页面。当前实现创建后按目标 URL 重新枚举、`select` 并 `activate`；找不到就报错，不重复创建。
- 命令行 `osascript` 成功不证明应用进程获授权。中转应用需独立验证其实际身份的自动化权限与 URL 事件处理。

## `-1743` 排查顺序

1. 核对实际安装的 Info.plist、代码签名、`NSAppleEventsUsageDescription` 和 `com.apple.security.automation.apple-events`，不能只看源码。签名有效不等于获得 TCC 授权，更不等于密码/通行密钥能力。
2. 应用通过 `AEDeterminePermissionToAutomateTarget` 请求控制原版 Arc。需用户真正允许，不点击代替用户同意、不写 TCC 数据库、不借用其他应用身份绕过拒绝。
3. 普通授权拒绝才引导到“系统设置 → 隐私与安全性 → 自动化”。若列表没有开关或不弹窗，先查 TCC 日志，不能反复让用户寻找不存在的开关。
4. 本次机器观察到 `kern.bootargs` 含 `amfi_get_out_of_my_way=0x1`；TCC 同期报告 `CS_PLATFORM_BINARY set but not AppleSigned`、`Policy disallows prompt`。这是该环境的排查证据，不表示所有 `-1743` 均由 AMFI 引起。现有诊断只检测该精确参数，不是完整的系统安全状态检测。
5. 分开读取 `sysctl -n kern.bootargs`（当前启动）和 `nvram boot-args`（下次启动）。修改 NVRAM 不能改变当前启动状态；未重启前不得宣称授权恢复。
6. 若用户选择恢复 AMFI：先解释软件兼容风险，取得明确同意，备份原参数，只移除对应禁用项并保留其他参数。通过 `osascript` 的 `do shell script ... with administrator privileges` 触发管理员密码弹框。不得顺带修改 SIP、关闭安全机制或自动重启；本次授权不构成后续任意修改启动配置的永久许可。
7. 重启后重新检查当前参数、实际授权请求和系统 URL 投递。恢复 AMFI 是排障步骤，不保证已解决授权问题；仍拒绝时继续按新日志诊断。

## 默认链接接管与回退

- 必须先以显式指定中转应用的系统 URL 事件验证打开和复用，再设置默认处理程序，避免让所有链接落入失败弹框。
- `--set-default` 在首次切换前保存原处理程序到用户 Application Support 下 `Arc Link Router/previous-handlers.json`。重复切换不覆盖旧备份，操作前核对它是否仍符合用户期望。
- HTTP/HTTPS 依次设置，存在部分成功的可能。命令返回后需重新 `--status` 核对两项；必要时用 `--restore-default` 回退，并再次核验，不能只凭退出码认定全部完成。

```bash
# 以下两项会改变默认浏览器，须用户已要求接管或恢复时才执行
"/Applications/Arc Link Router.app/Contents/MacOS/ArcLinkRouter" --set-default
"/Applications/Arc Link Router.app/Contents/MacOS/ArcLinkRouter" --restore-default
```

## 真实验收与状态报告

- 用本机临时 HTTP 服务及唯一测试路径，在真实 Arc 创建测试标签；记录原窗口、Space、标签身份，结束时只关闭自己的测试对象并恢复焦点。不把个人 URL、标题或凭据写入仓库。
- 验证首次打开标签数加一且正确聚焦；转移焦点后重复打开不增加标签并定位原页；不同查询参数不误合并；省略根路径能复用。需要跨 Space 时实际切换后验证，多窗口、无窗口启动及隐私窗口行为分别测试。
- 中转应用先通过 `open -a "/Applications/Arc Link Router.app" '<本机测试 URL>'` 验证系统投递，再在默认接管后通过不带 `-a` 的 `open '<本机测试 URL>'` 验证实际默认路由。HTTPS 接管另核对和验证，不用 HTTP 单例冒充两种协议都已验收。
- `~/Library/Application Support/Arc Link Router/last-result.json` 只有最近一次结果，不是完整审计日志。每次等待新的 `event`，再核对实际标签数量、活动标签及本机页面请求；文件存在、编译通过或 mock 不能代替端到端成功。
- 本次对话已观察：CLI 首次创建/聚焦、重复复用、查询差异、根路径和跨 Space 用例通过；中转应用签名与系统策略诊断通过，但授权和默认路由未通过。最后一次观察时已移除下次启动的 AMFI 禁用项，当前启动仍含该项，默认处理程序未切换。这是历史快照，后续须重新核验，不能当作当前机器永久状态。
- 后续重启后的实测已补充：当前启动不再含先前 AMFI 禁用项，已安装 Router 的显式系统投递可打开本机真实页面；重复投递返回新 `reused` 回执，原标签 ID 与数量不变。默认 HTTP/HTTPS 处理程序在该次观察中仍为 Aside，默认接管未验证。此后另以 Helper 通过真实内部搜索框命中验收，见专用参考；不能因此改写为 Router 处理了搜索框或默认路由已接通。后续任务仍需重新核验当前状态。
- 分别报告“脚本可用”“应用已安装”“授权成功”“默认处理程序已切换”“实际默认链接去重通过”“真实搜索框回车去重通过”。只声称实际完成的入口，不把其中任一项宣传为任意导航都能全局去重。
