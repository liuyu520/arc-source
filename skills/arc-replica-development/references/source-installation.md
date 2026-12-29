# 源码构建与本机安装

适用于本项目“重新安装源码版”“不需要公证”等请求。此流程使用当前工作树构建 Arc Replica，默认安装到 `/Applications/Arc Replica.app`，保留现有用户配置。只更新技能时核对本文和代码接口即可，无需实际执行安装、启动或集成检查。

## 确认目标与构建

- 从 [AppIdentity.json](../../../source/Sources/ArcReplicaDesign/Resources/AppIdentity.json) 和 [tools/arcdev/project.py](../../../tools/arcdev/project.py) 的 `app_identity()`、`app_path()` 获取版本、bundle ID、可执行文件名和产物路径，不固化历史版本号或哈希。
- 检查工作树、目标安装目录及正在运行的本项目实例。保留未提交修改，使用当前源码构建；普通重装不需要清空 SwiftPM 缓存。
- 若用户在构建通过后仍看到旧症状，先用 `NSRunningApplication.runningApplications(withBundleIdentifier:)` 或 `ps -axo pid=,comm=` 记录运行的 PID 和完整可执行路径，再比对该路径、构建包和目标安装包的二进制 SHA-256。同一个版本号和 bundle ID 可以对应不同构建。若磁盘包已替换，仍需确认旧进程退出并核对新进程实际启动。
- 原 `/Applications/Arc.app` 是独立样本应用。确认进程完整路径和 bundle ID 后，只正常退出需要替换的 Arc Replica 实例并等待退出，以提交会话和下载状态；避免按 `Arc` 模糊匹配批量结束进程。
- 重装只替换 app bundle，保留 `~/Library/Application Support/ArcReplica` 与 WebKit 网站存储；不重新导入原 Arc 配置、不刷新 Chromium 副本、不切换自动跟随模式。

若从上轮已验证的压缩包继续更新，先比较当前安装包、工作树和候选包。版本号相同时也可能已有其他任务更新了网站自动化或页面恢复逻辑。核对相关源码差异和对应二进制的专项报告，保留已安装的新功能，避免直接用较早的修复包降级。

并行工作复用 `source/.build/.arc-release.lock`，核实子进程继承锁句柄，持锁至交付校验结束。对照 `swift build --package-path source -c release --show-bin-path` 与已登记的 arm64 目录。遇到 `input file ... was modified during the build`，核对并发编辑，等输入稳定后重试或隔离本次源码快照。复用同一 SwiftPM 缓存，保留他人的修改，失败构建不能沿用旧包的测试结论。

核对构建输入、配置、架构和验收报告的哈希。已有匹配且验证通过的应用包可直接暂存。需要重建时，按项目缓存和空间预检要求在根目录执行

```sh
/usr/bin/arch -arm64 make build
file "source/.build/Arc Replica.app/Contents/MacOS/ArcReplica"
```

[build_app.py](../../../source/scripts/build_app.py) 会构建 Release 可执行文件和资源工具，打包 SwiftPM 资源、图标及 Info.plist。脚本在暂存目录完成签名和校验后替换构建产物。默认使用本地 ad-hoc 签名。设置 `ARC_REPLICA_SIGNING_IDENTITY` 可选取本项目的 Apple 团队证书。设置 `ARC_REPLICA_PROVISIONING_PROFILE` 时会匹配描述文件授权的证书，显式指定的证书也必须通过匹配。

本机普通安装沿用已确认的免公证选择，无需 Developer ID、notarytool 或 Apple 账号；这不代表具备系统密码或通行密钥权限。ad-hoc 签名仍需保留；无需关闭系统 Gatekeeper，也不得为启动关闭 AMFI/SIP 或设置绕过启动参数。若系统拦截，先检查目标包签名、entitlement、quarantine 来源及对应诊断报告；`codesign --verify` 通过不能排除启动时权限拒绝。脚本仅从 Apple 为本项目批准的 macOS 描述文件引入浏览器通行密钥权限。涉及凭据时先读[凭据与通行密钥](credentials-and-passkeys.md)。

## 安装并校验副本

1. 在 `/Applications` 下创建本次操作的暂存目录，用 `/usr/bin/ditto` 复制整个构建 app，保留 bundle 资源与权限。暂存目标和正式目标放在同一文件系统，以便重命名切换。
2. 对暂存副本执行 `codesign --verify --deep --strict`，核对 Info.plist 身份及可执行文件 SHA-256 与构建产物一致。复用 `tools.arcdev.project.digest` 的流式哈希实现。
3. 暂存验证通过后再次按 bundle ID 和完整路径查进程，用户可能在编译期间重新打开了应用。按[正常退出流程](#旧版取消退出)等待目标退出，切换前复核旧包哈希和 PID。发现另一个任务已更新磁盘包时重新比较。支持原子交换的同卷目录可用 `renamex_np(..., RENAME_SWAP)`，交换后暂存路径存放旧包。也可先把旧包重命名为备份，再移入新包。保留旧包到验证成功，切换失败时核清两侧身份再恢复。
4. 如果目标原先不存在，在正式切换前再次检查；若另一个安装过程已创建该路径，停止覆盖并重新检查目标。安装后再次验证正式路径的签名与可执行文件哈希。

已有用户授权的重装直接完成这些步骤；遇到目标身份不符或文件权限阻止时报告具体原因，不扩展为替换原 Arc 或修改用户数据。

## 旧版取消退出

按 bundle ID 和完整应用路径定位安装实例，调用 `NSRunningApplication.terminate()` 后等待该实例实际退出。请求已发出时，应用可能仍在通过 `prepareForTermination` 保存会话。不要用强制终止跳过会话保存、下载暂停或 Cookie 续期。如果退出超时或 Quit Apple Event 返回 `-128`（请求被取消），先核对该实例的窗口和退出状态。这个错误码本身无法确定是哪个窗口阻止了退出。[AppDelegate.swift](../../../source/Sources/ArcReplicaKit/Application/AppDelegate.swift)

若旧版开着未保存的密码表单，先暂存并校验新包。更新需关闭该表单时，确认用户同意放弃当前草稿或等用户关掉表单，再正常退出、替换和重启。密码验收仅使用合成账号与临时会话。

若确认停在旧版「更改图标」面板，保留正式包和已校验的暂存副本，让用户应用想保留的选择，或按 Esc 取消编辑。面板关闭后，在已有的更新授权内重新请求正常退出，确认进程结束再继续替换。等待期间可报告“新版已验证，安装待旧版退出”。若安装包与构建包的版本号相同，用可执行文件 SHA-256 区分两者。

## 安装版无头验收

`tools/validate_runtime.py --space-cookies` 默认检查构建目录。验收正式安装版时从项目根目录显式传入安装路径，复用 [run_app_check](../../../tools/arcdev/validation.py) 的临时会话、超时、截图复制和指纹核验。此检查不操作日常窗口。

根据改动选用 [ArcReplicaApplication.checkingHeadlessRuntime](../../../source/Sources/ArcReplicaKit/Application/ArcReplicaApplication.swift) 支持的模式。下例默认检查 Cookie。按表替换 `arguments` 和报告名，逐项核对安装路径、哈希、通过数和失败数，不硬编码历史总数。

| 验收目标 | 应用参数 | 报告名 |
| --- | --- | --- |
| [网页挂起、恢复与回收](../../arc-background-activity/SKILL.md#检查) | `--page-activity-only` | `installed-page-activity-checks` |
| 网站自动化和 cURL 响应 | `--website-automation-only` | `installed-website-automation-checks` |
| Little Arc 小窗 | `--little-arc-only` | `installed-little-arc-checks` |
| Space Cookie 隔离 | `--space-cookies-only` | `installed-space-cookie-checks` |

```sh
PYTHONPATH=tools /usr/bin/arch -arm64 python3 - <<'PY'
from pathlib import Path
from arcdev.project import SOURCE, app_path, digest, executable_path
from arcdev.validation import bundle_executable, run_app_check

installed = bundle_executable(Path("/Applications") / app_path().name)
expected = digest(executable_path())
if digest(installed) != expected:
    raise SystemExit("安装包与本次构建不同，请先核实目标")
report = run_app_check(
    "--runtime-test", "installed-space-cookie-checks",
    arguments=("--space-cookies-only",), executable=installed,
    disable_network=True, report_directory=SOURCE / ".build", timeout=70,
)
if (report["failed"] or not report["passed"]
        or Path(report["executable_path"]) != installed
        or report["executable_sha256"] != expected):
    raise SystemExit("安装版检查未通过，请查看报告和日志")
print(report["passed"], installed, expected)
PY
```

查看 `source/.build/installed-space-cookie-checks.profile.png`，按[隔离设置验收](../../arc-space-cookies/SKILL.md#验收)核对两行。缺图或失败时读同名前缀的 JSON 和日志。每种无头模式都须有应用端隐藏窗口的分支，仅去掉 `--foreground` 无法保证无头。专项检查与全量前台验收分开报告。

## 直接验证安装后的应用

`python3 tools/validate.py` 默认测试构建目录，`make relocation-check` 测试临时副本。仅在用户明确允许可见调试且需要完整前台验收时，在可交互桌面运行

```sh
/usr/bin/arch -arm64 python3 tools/validate.py --app '/Applications/Arc Replica.app' --foreground
```

`--app` 接受指定的 `.app`，并校验目标的 bundle ID 与可执行文件名。验收脚本复用本地 HTTP 夹具和临时 `ARC_REPLICA_STATE`。`--foreground` 通过 Launch Services 启动独立实例。超时时按当前用户、可执行路径和本轮独有的报告参数定位并终止测试进程。[run_app_check](../../../tools/arcdev/validation.py)

核对本轮 `analysis/installed-app-checks.json` 中 `failed` 为零，`executable_path` 位于指定包内，`executable_sha256` 与被测文件相符。`--app` 指向暂存或迁移副本时，报告也使用这个文件名，交付时写明报告中的实际包路径。

验收[网页链接与附件下载](webkit-navigation.md#网页链接与附件下载)时，`make download-checks` 默认测试构建目录。要验证安装包，复用 [DownloadFixture](../../../tools/validate_downloads.py) 的回环服务器，把同一组 `--fixture` 参数和 `executable=bundle_executable(app)` 交给 [run_app_check](../../../tools/arcdev/validation.py)，依次运行 `--download-test` 和 `--download-shutdown-test`，为安装版报告单独命名。核对两份报告的失败数、可执行路径和 SHA-256。临时会话验收完成后，若日常启动还未出现主窗口，按[启动等待钥匙串授权](#启动等待钥匙串授权)核对实际进程。

验收系统密码快捷键修复时，在可交互桌面使用上述安装版验收流程，在集成参数末尾追加 `--password-panel`。核对本轮报告中系统面板出现、退出后焦点恢复及表单未提交的结果。见[凭据与通行密钥](credentials-and-passkeys.md)。

涉及图标面板、Profile 归档设置或授权入口时，用 `bundle_executable(app)` 取得安装包内的 `executable`，再调用 `run_app_check('--runtime-test', 'installed-runtime-checks', executable=executable, disable_network=True, timeout=100)`。与上面的集成检查依次运行，让系统面板和键盘焦点属于当前被测实例。核对两份报告的失败数和可执行文件 SHA-256。检查失败时先诊断对应日志。

安装验证失败时检查 `analysis/installed-app-checks.log`，保留旧包和错误证据；若替换了已有版本，可恢复旧包，但恢复只算故障保护，不算新版本或密码功能修复完成。不要为等待重启而把已知启动会失败的包留在正式路径。

## 后台启动与进程核验

用户要求正常退出、更新并后台启动时，在目标实例已退出且安装版检查通过后，从正式路径执行普通启动，不带测试会话变量或外部网址。

```sh
/usr/bin/open -g '/Applications/Arc Replica.app' --args --background
```

`-g` 告诉 Launch Services 不激活应用。[AppDelegate.applicationDidFinishLaunching](../../../source/Sources/ArcReplicaKit/Application/AppDelegate.swift) 还会检查 `--background` 和 `pendingExternalURLs.isEmpty`，满足两项才用 `window.orderBack(nil)`，跳过前台激活与页面聚焦。普通启动和外链打开沿用原行为。已运行的实例不会重新执行启动分支。后台启动使用真实会话，不能当作无头测试。

用 `NSRunningApplication.runningApplications(withBundleIdentifier:)` 按 `executableURL` 筛选正式路径，确认新 PID 与旧 PID 不同、`isFinishedLaunching` 为真、`isTerminated` 为假。核对 `ps -p "$pid" -o pid=,args=` 中的路径和参数，启动后及数秒后复查 `isActive` 与进程存活状态。若用户已自行切入窗口，记录观察时机。短时未见新崩溃只说明启动阶段正常。

页面四边和扩展图钉另见[一打开就退出](webkit-navigation.md#一打开就退出)。核对最终安装二进制 SHA-256 与本轮报告一致，不沿用旧报告。最终报告安装路径、从 Info.plist 读取的版本、本地签名且未公证、实际检查结果及启动状态。授权入口可见、系统列表中获授权、真实密码回填/通行密钥登录要分别报告；本地签名检查通过不代表后两项已完成。仅本机重装无需运行 `make package` 或刷新历史交付件。

## 启动等待钥匙串授权

若安装包通过临时会话检查，日常启动却一直没有主窗口，按安装路径定位进程并检查 `NSRunningApplication.isFinishedLaunching`。持续为 `false` 时，可用 `sample <PID> 1` 查看主线程。已有凭据库的会话会在启动时调用 `CredentialStore.reload()`；若栈停在 `CredentialVault.existingKey` → `SecItemCopyMatching`，再核对前台应用是否为 `SecurityAgent`、屏幕上是否有它的授权窗口。[CredentialStore.swift](../../../source/Sources/ArcReplicaKit/State/CredentialStore.swift) · [CredentialVault.swift](../../../source/Sources/ArcReplicaCore/Persistence/CredentialVault.swift)

确认后向用户说明「新版已安装，主窗口正在等待钥匙串授权」。保留当前进程，让用户在系统弹窗中选择是否允许读取原有凭据，并直接在弹窗输入系统要求的密码。弹窗处理后，复查安装路径下的进程是否完成启动、主窗口是否出现，再报告正常启动。
