# ArcCore 原生运行时验证

0.6.0 已将 `BrowserSession` 接到同一套工作区 UI，默认程序仍使用 WebKit。Native 入口目前只供临时目录、合成会话及 loopback 网页验收，不是完整原账号/扩展兼容模式。

新增 `analysis/native-ui-checks.json` 验证正式 UI 中的原生视图、导航、缩放、独立 Profile Cookie、会话写入及运行循环正常返回。`tools/validate_native_ui.py` 仅在临时 app 内放置本机 ArcCore，保留原 helpers 和沙盒权限，结束后删除；原框架不进入应用/源码交付件。

`tools/native_probe.py --require-clean-shutdown` 额外核对原终止合约、正常退出、Cookie 落盘与 SQLite 完整性。`native-lifecycle-before.json` 记录了旧看门狗退出，`native-lifecycle-status.json` 记录改用 SDK 合约后的实际结果。`tryToTerminate` 接受后，配置中的 `quitRunLoopOnTermination` 会让 SDK 自行结束运行循环；不能在回调栈里重入 quit/close。页面状态用已验证的 KVO 通知，不通过高频轮询猜测。

真实独立副本的本轮复验见 [native-independent-clean-status.json](native-independent-clean-status.json)。用户在 macOS 系统窗口允许后，当前宿主已完成初始化、读取副本中原有 Cookie、写入合成 Cookie，并通过数据库完整性、实际目录隔离、SDK 正常退出及原 Arc 关键文件不变检查，退出码为 0。非夹具 Cookie 共 87 项，其中 86 项读取到非空值；报告不保存这些值，也不以此证明每个网站仍接受原登录态。此前的副本夹具记录保留在 `native-independent-status.json`。

个人 SDK 日志放在 `~/Library/Application Support/ArcReplica/Diagnostics/`，项目报告仅保留断言与计数。临时原生 UI 的 app 因嵌入本机框架而重新签名，报告分别记录来源程序 SHA、临时宿主 SHA 以及未改变的代码段 SHA，避免将签名差异误判为源码差异。

0.6.1 回归曾出现一次临时双 Profile 宿主的 SDK 清理看门狗退出（代码 2）：15 项页面检查通过，但 `run` 没有正常返回。证据保存在 [native-ui-teardown-failure.json](native-ui-teardown-failure.json)；同一来源程序随后复验通过 16 项检查并正常退出。该偶发现象的原因尚未确认，不以成功复验代替稳定性结论，也没有修改或重启已授权的个人副本宿主。

## 复用的原接口

`runtime_inventory.m` 动态加载本机框架，读取 Objective-C method encoding，保留结果于 `arc-core-runtime-api.json`。独立宿主复用原框架、原 Renderer helper、Profile 存储、导航和 Cookie API，没有重写 Chromium，也未调用密钥导出接口。

- `ArcBrowserApplicationConfiguration`：参数、Profile 父目录、产品类型、恢复策略和偏好 suite。
- `ArcBrowserApplication`：初始化、事件循环、Profile 加载和浏览器创建。
- `ArcBrowserContext`：同 Profile 的存储和网页内容。
- `ArcBrowser / ArcWebContents`：原生 Pane Host View、渲染、URL、标题、导航和 Cookie。

## ABI 校正记录

单靠 Objective-C 的 `@` 类型编码不能确认参数语义，早期宿主有错误判断，已按实际回调和隔离错误修正：

1. 应为 `ArcBrowserApplication.init(delegate)`，之后 `initialize(configuration)`。传反会在 `didInitializeBrowserProcess` 回调时把配置对象当作 delegate。
2. `createBrowser` 接收实际 `ArcBrowserContext`，`forWindow` 是窗口标识字符串；真实 `NSWindow` 用 `setWindow` 绑定。
3. `navigationController.load` 接收 `NSURL`，并非 `NSURLRequest`。
4. 不强制所有子进程使用通用 helper，交由原框架选用 Renderer/GPU 等变体，以保留原有 JIT 权限和封装约定。

早期的“请求临时目录”标志不视为隔离证明。当前验证另外检查 SDK 接受的路径、实际 `User Data/<context>` 目录、非隐私上下文和 Cookie 数据库。个人副本验证也核对原 Arc 的关键文件指纹。

## 钥匙串授权

早期主线程实际采样见 `native-engine-sample.txt`：

```text
ArcCore / ChromeMain
  SecItemCopyMatching
    SecKeychainItemCopyContent
      SecurityServer::ClientSession::decrypt
```

修正 ABI 后，临时测试钥匙串模式的网页和 Cookie 用例已通过。本轮个人独立副本使用真实系统钥匙串，用户已在系统窗口允许；当前进程随后完成全部夹具步骤并正常退出，现已没有等待授权的验证宿主。无需在聊天中提交密码。

没有用程序改写钥匙串 ACL，也没有导出密钥。宿主为本地开发签名，修正代码后重签名可能使系统再次要求验证该程序；这是系统的动作，不能把先前的许可意图当作系统已经完成读取。

## 重现

```sh
# 临时目录、合成 Cookie，不读取个人 Profile
ARC_NATIVE_TEST_KEYCHAIN=1 python3 tools/native_probe.py --report-prefix native-isolated

# 仅使用本机已准备的独立副本，原 Arc 目录不会作为启动目录
python3 tools/native_probe.py --independent-profile --report-prefix native-independent --timeout 0
```

源码在 `tools/native/engine_probe.m`。原框架复制到本机 `.tools/Arc Native Probe.app`，不进入交付压缩包。原 ArcCore 权利归原作者；独立宿主代码不改变其许可证。

宿主目前是验证程序，具有有界退出逻辑；完整的应用关闭、会话恢复、扩展操作界面和正式 UI 后端切换仍需继续验收，不能把当前用例视为完整浏览器集成。
