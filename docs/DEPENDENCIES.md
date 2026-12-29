# 依赖与工具链

运行时没有第三方 Swift 包，`source/Package.swift` 的依赖是本地 targets。保留 Swift 5 语言模式，使用 Swift 6 工具链构建；当前实际验证版本为 Swift 6.3.2、Python 3.12.10，构建目标为 Apple Silicon / macOS 14+。最低系统声明不等于已在该系统实际运行验收。

| 依赖 | 用途 | 配置与来源 |
| --- | --- | --- |
| Foundation、CryptoKit | Codable、文件存储、原 ID 确定性映射、指纹 | Apple SDK；ArcReplicaCore |
| SQLite3 | 只读独立 Chromium 副本中的网站图标数据库 | 系统 SDK；Core/FaviconRepository；无额外 Swift 包 |
| AppKit、SwiftUI、Combine | 原生窗口、界面、响应状态、图标绘制 | Apple SDK；Design / Kit |
| ImageIO | 检查图标尺寸并解码有界位图 | Apple SDK；Kit/TabGlyph |
| WebKit | 正式应用网页内核与每 Profile 网站数据仓库 | 系统框架；Kit/Engine/WebKit |
| SF Symbols | 系统控件图标与导入名称回退 | 系统提供；BrowserSymbol 与别名表 |
| ArcCheckSupport、CoreGraphics | 设计资源和矢量输出验证 | 共用 JSON 检查记录器与 Apple SDK；设计检查 |
| Python 标准库 | 构建、临时验收、复制、打包及 Mach-O 分析 | 没有 pip 运行依赖；共用逻辑在 tools/arcdev |
| swift-format、iconutil、codesign、ditto | 源码格式、应用图标、签名、交付打包 | 本机开发工具与 macOS 工具 |
| Ghidra、JDK、本机 decompiler | 可选静态分析链，应用构建不使用 | TOOLCHAIN.lock.json 锁定下载版本和哈希；bootstrap_ghidra.py 准备到 .tools |
| ArcNativeBridge | 独立编写的 Objective-C ABI 桥 | 本地 Clang target；不链接原 ArcCore，SwiftPM 默认启用 ARC |
| 本机 ArcCore 与原 helpers | 可选原生宿主和临时工作区验证 | 从本机安装包准备到本地/临时宿主，保留原布局与 helper 权限，不进入交付包 |

当前原生 probe 只接受已验证的 ArcCore 版本；新样本需要更新 ABI 证据和隔离用例。正式应用的 WebKit 实现和 probe 是两条构建路径，不能通过复制框架就宣称已替换正式内核。

添加第三方包时在 Package.swift 声明真实用途，提交 SwiftPM 生成的 Package.resolved，并在此记录来源、目标、许可和替代掉的逻辑。没有外部包时无需制造空锁文件。可复用的已有功能优先扩展 Core / Design / arcdev；与运行时无关的逆向工具继续保持可选。

独立实现的许可见 [source/LICENSE](../source/LICENSE)，原样本、商标和分析材料的边界见 [NOTICE](../NOTICE)。
