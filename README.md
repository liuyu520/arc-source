# Arc Replica

用 Swift、AppKit 和 SwiftUI 编写的原生 macOS 浏览器，日常浏览使用 WebKit。你可以把工作和个人标签分到不同的 Space，用命令栏找回打开的网页，或在 Little Arc 小窗里临时查看链接。

这是一个独立的非官方项目，复现了 Arc 的部分交互。仓库包含可编译的实现和[逆向分析资料](#逆向分析)，不含 Arc 官方源码或原版浏览器引擎。

[快速开始](#快速开始) · [功能速览](#已实现) · [从 Arc 迁移](#从-arc-迁移) · [使用指南](docs/USAGE.md) · [二次开发](docs/DEVELOPMENT.md)

![Arc Replica 起始页，左侧是工作区、固定标签和 Today，右侧是新标签页入口](analysis/replica-start.png)

## 快速开始

- **运行**需要 Apple Silicon Mac，最低部署目标为 macOS 14。本地浏览器扩展需要 macOS 15.4 或更高版本。
- **编译**需要 Swift 6 工具链、macOS 26 SDK、Python 3 和 Make。可使用 Xcode 或配套的命令行工具。项目没有第三方 Swift 包，也无需安装原版 Arc、Ghidra 或 JDK。详见[依赖与工具链](docs/DEPENDENCIES.md)。

> [!IMPORTANT]
> **本机有 Arc 数据时，常规启动会自动尝试导入。** 除工作区外，应用还会尝试导入历史、保存的密码、Cookie、图标、扩展和 Boost，并可能请求访问钥匙串。只想先看看界面，请选择下面的「独立试用」。

### 1. 从源码构建

```sh
git clone https://github.com/liuyu520/arc-source.git
cd arc-source
/usr/bin/arch -arm64 make build
```

构建成功后会生成 `source/.build/Arc Replica.app`。默认使用本地 ad-hoc 签名，未经 Apple 公证。构建日志中的 `ArcCore.framework not staged` 表示未找到可选的实验框架，不影响 WebKit 浏览。

### 2. 选择一种启动方式

选择**独立试用**时，在仓库根目录运行以下命令。应用会跳过自动导入，将试用会话单独保存。下次用同一命令即可继续。

```sh
ARC_REPLICA_STATE="$HOME/Library/Application Support/ArcReplica/Preview/session.json" \
  "source/.build/Arc Replica.app/Contents/MacOS/ArcReplica"
```

选择**常规启动**时，运行以下命令，或在 Finder 中双击构建好的应用。首次启动时如果没有可用的 Arc 配置，会从空白工作区开始。

```sh
make run
```

### 3. 试试这几个操作

1. 按 `⌘T`，输入网址或搜索词。再按一次 `⌘T`，输入网页标题，选择已有标签即可跳回去。
2. 按 `⌘D` 把当前 Today 标签固定在侧栏。想把工作和个人网页分开，可以在命令栏搜索「新建 Space」。
3. 按住 `Shift` 点击网页链接，用 Peek 预览。需要独立小窗时按 `⌥⌘N`，在小窗中按 `⌘O` 可将当前标签移回 Space。

## 已实现

| 想做什么 | 从这里开始 |
| --- | --- |
| 整理工作区 | 用 Space 区分任务，在侧栏拖动标签、嵌套文件夹或添加 Tag。同一 Profile 的 Favorites 在多个 Space 间共享。 |
| 同时查看两个页面 | 在命令栏搜索「分屏」，并排查看网页。只想临时打开链接时，用 [Little Arc](docs/USAGE.md#little-arc-设置)。 |
| 在同一网站登录不同账号 | 用不同 Profile 隔离网站数据，或只为指定网站开启[按 Space 隔离 Cookie](docs/USAGE.md#按-space-隔离-cookie)。 |
| 找回关掉的网页 | 按 `⇧⌘T` 恢复最近归档，或按 `⌘Y` 打开资料库，查看归档、历史和下载。下载支持暂停和续传。 |
| 调整网页外观 | 在「设置 → Boost」为当前网站添加 CSS 或脚本。侧栏也可以按网址前缀改变标签颜色和图标。 |
| 减少重复操作 | 用[网站自动化](docs/USAGE.md#管理与运行网站自动化)编排填写、点击、等待和同源请求。页面菜单还可复制 Markdown 链接、生成二维码、截图和标注。 |

更多操作见[使用指南](docs/USAGE.md)。按 `⌘,` 打开设置，可搜索设置项或修改快捷键。

### 安装本地浏览器扩展

在 macOS 15.4 及以上版本，切换到目标 Profile，点工具栏拼图图标，选择「安装本地扩展…」。可选择含 `manifest.json` 的文件夹、清单文件本身或 ZIP / CRX 包。安装前请核对权限和来源。

扩展兼容性取决于 WebKit 支持的 API。应用不验证本地 CRX 发布者签名，也不支持从 Chrome 网上应用店直接安装。详见[扩展管理](docs/USAGE.md#管理扩展)。

## 从 Arc 迁移

应用只读原版 Arc 的数据，导入后默认独立保存。**工作区导入成功不保证网站仍保持登录。** 如果要迁移最新的登录数据，请先退出原版 Arc。

| 需求 | 操作与结果 |
| --- | --- |
| 第一次迁移 | 常规启动会查找本机 Arc 配置，核对后导入 Space、标签、收藏、文件夹、分屏、配色和归档等。可在「设置 → 同步 → 原版 Arc」查看来源。 |
| 补齐历史或登录数据 | 在「设置 → 同步 → 离线数据」查看进度、跳过项并重试。「复用原版 Arc 的浏览器 Cookie」默认开启，关闭后不会删除已导入的 Cookie。 |
| 接收原版的后续改动 | 在「设置 → 同步 → 原版 Arc」开启「与原版 Arc 实时同步」。开启时立即检查，之后每 5 分钟单向合并，也可手动检查。遇到冲突时保留本机值，等待你选择。 |
| 重新导入整个工作区 | 选择「重新继承原 Arc 配置」。应用先备份当前会话，再重新导入。 |

常规会话保存在 `~/Library/Application Support/ArcReplica/session.json`，同目录下有 `session.json.backup` 和备份目录 `Backups/`。详见[数据来源与同步方式](docs/USAGE.md#数据来源与同步方式)。

暂不支持原版 Arc 账号云同步、Arc Max 云服务和 Easel 云端正文。WebKit 与 Chromium 的网站兼容性和扩展能力也有差异。详见[功能对照与已知限制](docs/ARC-FEATURE-GAPS.md)。

## 开发与验证

用 Xcode 打开 [source/Package.swift](source/Package.swift)，或在仓库根目录使用 [Makefile](Makefile)。

| 命令 | 用途 |
| --- | --- |
| `make help` | 查看常用构建和检查命令 |
| `make debug` | 构建开发版应用，与发布版使用同一输出位置 |
| `make check` | 运行 Python 单元测试、核心模型和设计资源检查 |
| `make web-ui-checks` | 构建后用临时会话和本地测试页面验证 WebKit 交互 |
| `make profile-checks` | 用合成数据验证 Profile 复制流程 |

完整的 `make ui-checks` 还会读取本机 Arc 配置。更多测试入口和模块职责见[二次开发指南](docs/DEVELOPMENT.md)、[图标资源](docs/ASSETS.md)和[性能记录](docs/OPTIMIZATION.md)。

> [!NOTE]
> [构建脚本](source/scripts/build_app.py)在本机找到 `ArcCore.framework` 时，会将它复制进应用包供[实验性运行时](analysis/NATIVE-RUNTIME.md)使用。分发前请检查 `Contents/Frameworks/`，避免把原版框架随应用发布。

提交 Issue 时，请附上 macOS 版本、芯片型号、复现步骤、预期结果和实际表现。请先遮盖截图与日志中的个人信息，勿上传会话文件、密码库、Cookie 或含凭据的自动化规则。

## 逆向分析

分析样本为 Arc for macOS 1.168.0（88413）。可以从[架构与实现映射](analysis/RECON.md)开始，结合[样本信息](analysis/bundle.json)、[Swift 类型](analysis/swift-types.json)、[源文件路径线索](analysis/source-paths.json)、[字符串引用](analysis/string-references.json)和 [ARM64 指令](analysis/disassembly/)核对结论。

<details>
<summary>在本地复现静态分析</summary>

先准备本机 Arc 安装包。以下命令会更新 `analysis/` 中的分析结果，建议在没有未保存改动时运行。

```sh
python3 tools/recon.py --app /Applications/Arc.app
python3 tools/disassemble.py
```

如需生成 Ghidra 工程和反编译输出，先用 `python3 tools/bootstrap_ghidra.py` 将[锁定版本的工具链](TOOLCHAIN.lock.json)准备到 `.tools/`，再运行 `python3 tools/run_ghidra.py`。已有环境可通过 `--ghidra` 和 `--jdk` 指定路径。

分析过程和证据的适用范围见[分析方法](analysis/METHOD.md)。原版可执行文件、Ghidra 工程和反编译输出不随仓库分发。

</details>

## 许可与归属

独立实现采用 [MIT 许可证](source/LICENSE)。Arc 是 The Browser Company 的产品及商标。原版软件和分析材料的归属见 [NOTICE](NOTICE)，不在本项目的 MIT 授权范围内。
