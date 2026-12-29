# 分析、验收与交付

## 针对证据的逆向

先读 [RECON](../../../analysis/RECON.md) 和 [METHOD](../../../analysis/METHOD.md)。固定样本版本、架构、UUID 和哈希，先检查资源接口、schema 与元数据，再选择需要反编译的关键机制。当前样本是 Arc `1.168.0 / 88413`，分析使用 arm64 slice；换样本后必须重新建立地址与格式证据。

复用已有管线，只有当前任务需要刷新分析时才执行：

```sh
python3 tools/recon.py --app /Applications/Arc.app
python3 tools/disassemble.py
python3 tools/bootstrap_ghidra.py
python3 tools/run_ghidra.py
```

- [recon.py](../../../tools/recon.py) 生成样本清单、Swift 类型、源码路径及 thin binary；[disassemble.py](../../../tools/disassemble.py) 根据字符串引用筛选函数，并导出有范围的指令和调用边界。
- FAT 文件的偏移基于选定 slice；`LC_FUNCTION_STARTS` 是函数边界依据，Swift 相对指针和 `ADRP + ADD` 提供可复核证据。附近残存符号及其巨大正偏移不是实际函数名。
- 对 thin arm64 使用现有有界反汇编方式。此前 `llvm-objdump --macho --disassemble --start-address` 对 universal ArcCore 忽略范围并展开巨量输出，不能照搬该组合处理大框架。
- [bootstrap_ghidra.py](../../../tools/bootstrap_ghidra.py) 按 [TOOLCHAIN.lock.json](../../../TOOLCHAIN.lock.json) 准备项目内工具。Ghidra 12.2 使用 Java 25，并补编 mac_arm_64 decompiler；复用脚本，避免重做下载器或全局切换开发工具。
- [run_ghidra.py](../../../tools/run_ghidra.py) 以 `-noanalysis` 导入，由 [ArcEvidence.java](../../../tools/ArcEvidence.java) 选择性反编译。它会 `-overwrite` 同名项目；若已有人工分析，先保留该项目。工具/JDK 路径可用 `--ghidra`、`--jdk` 指定。

对照 `analysis/bundle.json`、`swift-types.json`、`string-references.json`、`function-targets.json`、`disassembly/` 与 `decompiled/manifest.json`。元数据只能证明类型/字段；当前伪代码仍有未解析调用、未导入依赖和 `undefined`。不能据此声称恢复完整 Swift 工程。

推广调查时，围绕用户操作记录触发、输入、状态变更、持久化与失败恢复。区分快捷项和运行页面、配置名和实际 Profile 存储、分屏模型和真实视图挂载。对不同二进制先验证解析器边界，现有脚本不覆盖全部 FAT64、arm64e PAC 和复杂 Swift typeref。

判断某个原版能力是否已经迁移时，先读 [原版功能缺口](../../../docs/ARC-FEATURE-GAPS.md)，并按 [arc-feature-gaps](../../arc-feature-gaps/SKILL.md) 的完成度规则对照源码。它把“原版存在该模块或文案”与“复刻版尚无实现”分开记录，并给出各自的复用入口。不要因为原版有对应 Swift 类型就认定复刻版已实现，也不要因为模型里已有某个字段（例如 `BrowserTab.muted`）就认定运行时已生效。这类文档固定引用 `analysis/swift-types.json` 的类型与字段、`analysis/source-paths.json` 的模块路径线索和原版可执行文件的字符串；数量随样本变化，从当前文件读取。原版功能还受账号与服务端影响，例如 Easel 正文依赖云文档。

## 构建与有针对性的验收

模块边界、资源打包与共用工具的约定见 [结构与资源开发](structure-and-assets.md)。在项目根目录用 `make debug` / `make build` 构建；原脚本入口仍可使用：

```sh
cd source
python3 scripts/build_app.py
```

产物是 `source/.build/Arc Replica.app`，本地 ad-hoc 签名，目标 arm64 / macOS 14+。目标最低系统与实际测试系统分开记录。启动旧复刻版时注意正在运行的进程可能仍加载旧二进制；需要重启时只处理本项目实例并保留会话。

用户要求“重新安装源码版”时，按[源码安装](source-installation.md)完成复制到“应用程序”、安装目标验证与启动；构建目录可运行不等于已经安装。仅本机安装无需更新交付压缩包。

| 改动范围 | 检查命令 |
| --- | --- |
| 领域模型、导入解析、状态引用 | `make core-checks`，生成 `analysis/core-checks.json` |
| 设计资源、图标与别名 | 在项目根目录执行 `make design-checks` |
| SwiftPM 资源查找、应用打包或 bundle 名称 | `make relocation-check`，生成 `analysis/relocated-app-checks.json`；没有 `analysis/relocation-checks.json`。同时核对 app 内资源落点 |
| 正式应用交互与浏览能力 | 在项目根目录执行 `python3 tools/validate.py` |
| Arc 结构继承及原来源不变性 | 在 `source/` 执行 `swift run -j 4 ArcConfigTool`；界面检查在项目根目录执行 `python3 tools/validate_arc_import.py` |
| 独立模式、迁移、显式跟随与合并 | 在项目根目录执行 `python3 tools/validate_arc_follow.py` |
| 后台配置读取、迟到结果和手动继承事务 | 同一 `validate_arc_follow.py` 已包含可阻塞队列与退出快照检查；复用合成来源 |
| Little/Peek 释放、分屏缓存、命令与 Profile 上下文 | `make runtime-checks` |
| 下载暂停、重启续传及实际退出 | `make download-checks`，包含来源标签关闭及带 Cookie 的真实 HTTP 夹具 |
| 工作区模型规模 | `make performance-checks`；分别报告冷查询与缓存查询，不加载个人网页 |
| Profile 复制器 | `make profile-checks`，生成 `analysis/profile-clone-unit-checks.json`；使用合成目录 |
| ArcCore 适配 | 按[原生运行时参考](native-runtime.md)运行对应隔离或个人副本用例 |

自建界面夹具用 `ARC_REPLICA_STATE=/temporary/session.json` 隔离会话；仅配置验收可加 `ARC_REPLICA_DISABLE_NETWORK=1`。合成输入不能替代真实视图/引擎的行为验收，文档修改则无需启动浏览器。

Core/Design 的 JSON 检查沿用 `ArcCheckSupport`，界面验收沿用 `tools/arcdev/validation.py`。`make check` 和 `make ui-checks` 分别聚合这两类检查，不因一次结构重构另写运行器；后者不包含全部 runtime/download/native/performance 检查，按改动范围补选。当前优化汇总见 [optimization-validation.json](../../../analysis/optimization-validation.json)，先前结构重构见 `analysis/structure-validation.json`；`analysis/validation.json` 和 zip 是打包时的快照，不能直接证明后来修改的源码已经发布。

网页标题可能晚于导航完成回调，用有界等待核对预期状态。关闭、跨 Profile 移动或挂起后的迟到回调必须核对 controller 身份、Profile 与当前状态，避免改写新会话。验收报告应记录最终可执行文件 SHA；重建后原界面报告可能已不对应新产物。

最终应用有改动时，仅复用来源指纹仍匹配的应用报告；临时原生宿主重签名按[原生参考](native-runtime.md)区分来源 SHA 与宿主 SHA。综合通过数、原生正常退出、历史性能测量与原 Arc 不变证明分别核对，保留未重测的版本和偶发失败记录；测试数量不设永久门槛。只更新技能时验证 frontmatter、引用路径与说明即可，不重建应用、不更新历史验收结果，也不触发个人数据或钥匙串流程。

## 核心 UI 自动化回归

用户要“全面测核心功能、关注高频操作”时，从项目根目录运行 `make core-ui-checks`。该目标构建发布版，再串行运行工作区、网页、窗口与登录状态、下载套件。用户明确不要编译或打包时，不要跑这个目标。单独定位失败时，下表命令沿用已构建的应用，并把 `ARC_REPLICA_UI_REPORT_DIR` 指到新目录，避免盖掉别的 SHA 留下的记录。各组入口见 [Makefile](../../../Makefile)。

| 要复测的操作 | 命令 | 核验结果 |
| --- | --- | --- |
| 命令栏搜索与改址、前进后退、刷新、页内查找、固定、切换 Space、分屏、归档、重开与历史 | `python3 tools/validate.py --workspace` | `browse` 与 `reopen` 启动两个独立进程，共用临时会话文件和同一 HTTP 夹具。核对重启后选中的 Space、标签和实际显示的网页。 |
| 网页交互与窗口命令 | `make web-ui-checks`、`python3 tools/validate_runtime.py` | 网页套件会扣住左侧导航，先在右侧输入，再放行并继续输入。核对两次输入所在的字段和侧栏搜索状态。运行时套件检查窗口、侧栏和 Profile。 |
| 登录状态、Cookie 续期和退出弹窗 | `python3 tools/validate_cookie_lifetime.py` | 从进程外观察退出顺序，再用新进程核对保存的标签和受保护页面返回的身份。见[登录 Cookie 验收](credentials-and-passkeys.md#审查与验收登录-cookie)。 |
| 下载、暂停、续传及下载中退出 | `make download-checks` | 复用同一临时会话启动第二个进程，在下载列表点「继续」，核对服务端收到带原身份的非零 Range 请求，并核对最终文件。 |

上表的命令都不会构建。`swift build` 只更新 `.build/debug` 里的产品，不会更新 `source/.build/Arc Replica.app`。改了应用源码之后单独复测，先在项目根目录运行 `python3 source/scripts/build_app.py --debug`，再跑对应的命令。判断检查的是不是新程序，比较报告里的 `executable_sha256` 和构建前的值：源码改了这个值却没变，说明跑的是旧程序，这一轮结果不能用来证明改动，哪怕它和改动前完全一致。

校验期间不要改源码：验证器发现可执行文件在跑的过程中变了会直接判失败，并删掉这一轮的报告。每条验收命令从项目根目录直接运行，不要放在后台、接管道或者外面再套一层轮询，否则退出码会被盖住。窗口套件目前以非零退出码结束，因为 `checkSnapshotEdits` 的四项取色检查在未改动的构建上同样失败，见 [界面绘制](../../arc-ui-paint/SKILL.md) 的验证一节；判断有没有回归，看的是这四项之外的失败项。

测用户等待时间时运行 `make ui-latency-checks`。将性能报告与功能回归一起交付时，核对两份报告的 `executable_sha256`。样本分组与主线程定位见 [Space 切换与命令栏延迟](runtime-and-performance.md#space-切换与命令栏延迟)。

扩充工作区用例、夹具页面、identifier 或失败探针时，按 [Agent 验收](../../arc-agent-checks/SKILL.md)。不要在这里再写一套场景名或查找规则。

先看 `analysis/core-ui-checks.json` 中的 `first_failure` 和各阶段 `status`。缺报告时，用阶段是否启动区分失败与未执行；进程超时但报告文件已经存在时，按 [Agent 验收](../../arc-agent-checks/SKILL.md) 读已写入的断言，不要当成完全没有跑。打开分报告时核对 `run_id`、`executable_sha256`。工作区应有 `workspace-browse-checks.json` 和 `workspace-reopen-checks.json` 两份，首阶段失败会跳过重开。遇到偶发失败，保留首次失败的断言，单独报告同一构建下的复测轮数和结果。一次失败随后通过时，区分已查明的夹具缺口与仍未证实的失败原因。不要把套件超时加长来代替一次不返回的调用。[工作区启动脚本](../../../tools/validate.py) · [共用报告与指纹校验](../../../tools/arcdev/validation.py)

### 地址栏在窗口测试中拿不到键盘焦点

若工作区停在 `Command field failed to focus`，同时窗口测试打印 `active false key false`，先查测试时谁在前台。运行期间用 `lsappinfo info -only bundleID "$(lsappinfo front)"` 查看前台应用，再查同一时段的系统日志：

```sh
/usr/bin/log show --last 5m --style compact --predicate 'process == "WindowServer" AND eventMessage CONTAINS "Denying Arc Replica the right to be in front"'
```

若前台为 `com.apple.UserNotificationCenter` 且日志含 `cursor securing is active`，表明 macOS 正为系统对话框保留输入。由用户处理提示后，对同一构建串行复测 `python3 tools/validate.py --workspace --foreground` 和 `python3 tools/validate_runtime.py`。保留首次失败记录和 `window.isKeyWindow` 断言。若测试窗口已获得前台焦点，继续检查命令栏字段的 `currentEditor()` 与窗口的 `firstResponder` 是否相同。

### 下载提示框的关闭验证

下载测试点到无法解析的链接后，若崩溃栈同时出现 `NSSheetMoveHelper.closeSheet` 和 `AppKitDialogBridge`，检查用例是否在系统关闭弹窗前直接清空了 `store.message`。关闭动作复用 `RuntimeUIRunner.dismissSheet`：它点「好」后等到 `attachedSheet == nil` 且 `store.message == nil`。AppKit 按钮执行动作后仍可能返回 `false`，所以不要用返回值判断弹窗已关。分别报告“按钮未出现”和“点击后弹窗仍在”。单独复测用 `make download-checks`。[下载用例](../../../source/Sources/ArcReplicaKit/Diagnostics/DownloadUIRunner.swift)

## 交付

仅在请求包含交付或更新交付件时执行 [package_delivery.py](../../../tools/package_delivery.py)，也可用 `make package`。它会要求 Core/Design 等相关检查通过、最终程序 SHA 匹配，验证签名及解压后的程序，再打包应用与源码分析。

```sh
python3 tools/package_delivery.py > analysis/package-delivery.log
```

不要将 stdout 重定向到将被收入归档的 JSON：生成中的文件会被归档并计算哈希，随后继续写入造成自引用及过期校验。用已排除的 `.log` 或项目外临时文件。

交付件位于 `artifacts/ArcReplica-macos-arm64.zip`、`artifacts/ArcReplica-source-and-analysis.zip`，校验清单为 `SHA256SUMS`。沿用脚本对 `.tools`、`.build`、Ghidra 工程、原二进制、日志和私人会话的排除；仍需确保新增分析输出不含个人正文，因为排除规则不识别任意文件中的敏感内容。技能引用现有工具，不内嵌 Arc 框架、可执行文件或真实配置。
