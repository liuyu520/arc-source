# 图标与设计资源

所有受版本控制的设计输入位于 `source/Sources/ArcReplicaDesign/`。使用 Apple 系统符号和本项目原有的独立绘图，不提取或复制原 Arc 的图标库。

| 内容 | 编辑入口 | 使用方 |
| --- | --- | --- |
| 控件系统图标 | `Icons/BrowserSymbol.swift` | `Image(symbol: .close)` 等类型化调用 |
| 原 Arc 图标名称别名 | `Resources/Icons/NativeSymbolAliases.json` | `NativeSymbolCatalog`；无效名称会回退到有效系统图标 |
| 原配置 emoji、文件夹和标签图标 | `ArcReplicaKit/UI/Components/NativeArcIcon.swift` | 沿用原导入数据，emoji 与原始字段不变 |
| 应用图标矢量数据 | `Resources/Icons/AppIcon.json` | `AppIconArtwork` 和 `ArcAssetTool` |
| 应用身份及版本 | `Resources/AppIdentity.json` | 构建 Info.plist、窗口标题与应用菜单 |
| 共用布局尺寸和颜色转换 | `Theme/ReplicaTheme.swift`、`Theme/Color+Hex.swift` | Workspace 和其他功能界面 |
| 网站图标数据与私有缓存 | `ArcReplicaCore/Persistence/FaviconRepository.swift` | 保存 WebKit 加载的页面图标，兼容独立 Chromium 副本，按网站存储与 URL 区分 |
| 网站图标显示与解码 | `ArcReplicaKit/UI/Components/TabGlyph.swift` | 自定义图标优先，缺少数据时使用字母或系统图标 |

## 修改应用图标

`AppIcon.json` 沿用原 `icon.swift` 的 1024 坐标系和圆角。底色和字母颜色怎么改见 [应用图标颜色](../skills/arc-app-icon/SKILL.md)。调整画布、圆角、RGB 颜色、线宽和点坐标后，在项目根目录执行：

```sh
make assets
```

输出在 `source/.build/DesignAssets/`：完整 `ArcReplica.iconset`、1024 PNG、可缩放 PDF 与 SVG。PNG、PDF 和 iconset 由同一 AppKit 绘制函数生成；SVG 从同一几何数据导出，供编辑器和预览使用。这里的坐标原点在左下，SVG 已包含 Y 轴转换。修改 JSON 后重新导出，避免分别维护多个尺寸的位图。

`make debug` / `make build` 会自动运行同一资源工具，经 `iconutil` 生成 `.icns`，复制 SwiftPM 资源到 `Contents/Resources/` 后签名。不要手动修改已签名 app 内的文件作为源资产。ArcDesignChecks 验证符号可用性、导入名称回退、位图尺寸/透明度、完整 iconset 及 PDF/SVG 可读性；界面检查额外确认资源从 app 自身读取。

## 新增系统图标与别名

新增控件图标时在 `BrowserSymbol` 添加有语义的 case，再通过 `Image(symbol:)` 使用。动态导入的名称使用 `Image(resolvingSymbol:fallback:)`，原数据仍保留在会话中。不要把动态字符串强制变成 enum 后丢弃未知值。

导入别名按原名称映射至系统 SF Symbol。原生图标的 `icon`、`symbol`、整数 emoji 和 Unicode emoji 仍由现有组件解析，别名表只负责名称映射。系统符号随操作系统提供，不需要引入额外第三方图标包；测试结果只说明实际运行系统，新增符号需考虑 Package.swift 声明的最低系统版本。

原 Arc Space 的主题色和侧栏宽度来自继承配置，共用设计默认值只用于缺少配置时，不能覆盖用户导入的配色和宽度。
