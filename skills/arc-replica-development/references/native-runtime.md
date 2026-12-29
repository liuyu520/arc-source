# 原生运行时

先读 [NATIVE-RUNTIME](../../../analysis/NATIVE-RUNTIME.md) 与相关 `analysis/native-*-status.json`，确认是否已有宿主在等待。复用 [native_probe.py](../../../tools/native_probe.py)、[engine_probe.m](../../../tools/native/engine_probe.m) 和 [runtime_inventory.m](../../../tools/native/runtime_inventory.m)，不要并行启动多个宿主争用同一副本或重复触发授权。

当前宿主验证的 ArcCore 版本是 `155.0.8059.40`，脚本有版本检查。遇到新版本先更新接口证据与隔离用例，再更新适配和版本约束；不能只删除版本检查。接口编码记录在 [arc-core-runtime-api.json](../../../analysis/arc-core-runtime-api.json)。Objective-C 的 `@` 只说明对象类型，不足以确定参数语义。

## 已核实的 ABI 契约

| 接口 | 参数或调用约定 |
| --- | --- |
| `ArcBrowserApplication.init` → `initialize` | 先以 delegate 初始化对象，再传 configuration；传反会在进程初始化回调中崩溃 |
| `createBrowser(context, withDelegate, forWindow)` | 第一个参数是实际 `ArcBrowserContext`；`forWindow` 是 `NSString` 窗口标识 |
| `browser.setWindow` | 单独绑定实际 `NSWindow` |
| `navigationController.load` | 接收 `NSURL` 与 initiator origin，不能换成 `NSURLRequest` |
| 原生方法返回值 | `run` 是 `NSInteger`，导航 load/back/forward/reload 返回对象，contents.stop 为 void；沿用共用 ABI 声明，不能只因参数能调用就视为签名正确 |
| `contents.createPaneHostView` | 挂到真实视图树后调用渲染 bootstrap；只有模型中有 URL 不证明渲染成功 |
| `configuration.profilePath` | 指向包含 `User Data/` 的根目录，例如 `…/ArcReplica/Chromium`；内核在其下生成 `User Data/<context>` |
| Chromium helpers | 保持原框架结构及 Renderer/GPU 等变体选择；通用 `--browser-subprocess-path` 曾造成缺少 JIT 权限和 V8 CodeRange 失败 |
| `ProbeApplication` | 保留 `CrAppProtocol.isHandlingSendEvent`、`CrAppControlProtocol.setHandlingSendEvent` 约定 |
| `tryToTerminate` | 返回 AppKit 风格答复；启用 `quitRunLoopOnTermination` 后由 SDK 清理并返回 run，接受回调栈内不能重入 quit/close |

ABI 声明集中在 [ArcCoreABI.h](../../../source/Sources/ArcNativeBridge/ArcCoreABI.h)，由正式桥接与 probe 共用。页面状态复用已验证的 KVO；退出接受标志在桥接层同步记录，因为 Swift/主队列回调可能来不及在 SDK 结束循环前执行。接受退出不等于已正常退出，还要记录实际 run 返回与退出码。

本机 `.tools/Arc Native Probe.app` 使用安装的 Arc 框架，和 `make native-framework` 不是同一条查找链。`make native-framework` 在私有 Application Support 留一份已验证副本。`make build` 仅在该副本存在时把它放进应用包并先做 ad-hoc 签名；这时 `make package` 打出的应用压缩包会带上框架。源码与分析压缩包仍然排除框架，不要把框架提交进仓库。这不改变默认 WebKit。不要因普通文档修改重编译或重签宿主：开发签名的代码变化可能再次触发系统钥匙串验证。

## 分层验证

先使用临时目录与合成 Cookie：

```sh
ARC_NATIVE_TEST_KEYCHAIN=1 python3 tools/native_probe.py --require-clean-shutdown --report-prefix native-isolated
```

这里的测试钥匙串仅用于临时 Profile。查看 `analysis/native-isolated-status.json` 和对应 probe 报告，核对初始化、非隐私上下文、loopback 标题、原生视图挂载、Cookie 与实际文件目录。`profilePath` 或 `independent_profile_requested` 等请求标志本身不能证明隔离；必须检查实际 `User Data/<context>` 落点和 Cookie 数据库。

验证工作区适配使用 `make native-ui-checks`，复用 [validate_native_ui.py](../../../tools/validate_native_ui.py) 和 `BrowserSession`/`NativeSession`。它只接受临时会话、临时 Profile、mock Keychain 与 loopback 内容；[prepare_framework](../../../tools/arcdev/native.py) 在临时 app 内保留本机框架、Renderer helpers 与原沙盒布局，结束后删除。框架放在包外曾导致 helper 文件访问失败，不能靠关闭沙盒绕过。普通启动继续使用 WebKit。

只有任务需要且独立副本已准备好时，继续个人副本验证：

```sh
python3 tools/native_probe.py --independent-profile --require-clean-shutdown --report-prefix native-independent-clean --timeout 0
```

此模式只使用 `~/Library/Application Support/ArcReplica/Chromium` 下的副本，并对照原 Arc 关键文件指纹。不能把原 Arc 用户目录传给宿主，也不能给个人副本启用 `ARC_NATIVE_TEST_KEYCHAIN`。`--timeout 0` 用于已经获准、需要等待系统窗口的运行；保持可观察的执行会话，不因暂时无输出反复重启。

当前个人副本的正常退出结果见 [native-independent-clean-status.json](../../../analysis/native-independent-clean-status.json)，旧 `native-independent-status.json` 保留为历史证据，不能用隔离报告替代。用户已在系统窗口允许，当前记录证明初始化、原有 Cookie 值读取、合成 Cookie 落盘、SQLite 完整性、目录隔离、正常退出及原 Arc 关键文件不变。报告不存 Cookie 值，SDK 个人日志放在私有 Application Support/ArcReplica/Diagnostics。Cookie 可读取不证明网站仍接受登录态；扩展、完整会话恢复及通用内核切换仍需实际验收。

## 重签名与退出失败证据

临时 app 加入框架后重新签名会改变可执行文件整体 SHA。沿用报告的 `source_executable_sha256` 核对来源程序，`executable_sha256` 记录实际临时宿主，`native_host_code_sha256` 校验当前工具覆盖的 `__text` 段，并核对 `application_code_unchanged_after_signing`。不要要求重签后的完整 SHA 等于来源 SHA，也不能忽略所有指纹差异。

双 Profile 临时宿主曾在页面检查通过后触发 SDK teardown watchdog，见 [native-ui-teardown-failure.json](../../../analysis/native-ui-teardown-failure.json)。此类退出失败先保存阶段、来源 SHA、退出码和缺失的运行循环返回；确需复验时做有界的同来源程序诊断，不循环重启直到变绿。成功复验与先前失败并列报告；失败重复或原因未确认时停止盲目重试，保留稳定性限制。不要把页面检查通过、看门狗强制退出或一次成功复验写成生命周期问题已解决。

## 钥匙串阻塞

已观察到的调用栈在 [native-engine-sample.txt](../../../analysis/native-engine-sample.txt)：`ChromeMain → SecItemCopyMatching → SecKeychainItemCopyContent → SecurityServer…decrypt → mach_msg`。再次卡住时先采样并检查系统窗口，区分等待授权、ABI 崩溃和渲染失败；超时标签本身不能证明仍是同一个原因。

本次会话中用户已授权在 macOS 窗口允许该宿主并继续验证，无需再次询问意图；此授权限于本项目的宿主和本机独立副本。该许可不能替代系统实际完成解锁。若系统窗口仍待操作，报告准确的程序名、等待原因和当前状态，保留等待会话；不要索取聊天密码、导出密钥或改写钥匙串 ACL。此前 System Events 因辅助功能权限被拒绝，不应为自动点击授权扩展成无关的全局权限变更。

隔离初始化、渲染或 Cookie 失败时，按对应失败证据修正后再运行一次相关用例；确认是系统交互阻塞后等待实际状态变化。报告应包含退出状态和相应可执行文件指纹；不要用历史 `native-engine-status.json` 覆盖更新的分层报告结论。
