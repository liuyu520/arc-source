---
name: arc-app-icon
description: >
  在 arc-replica 调整 Dock 或应用图标的底色和字母颜色。
  用户说 Dock 图标、应用图标、再亮再深、字母 A 改颜色、strokeColor 或 AppIcon.json 时使用。
  只改这一份矢量数据和它的设计检查。不改侧栏网站图标、Space 图标或控件符号，不手改已签名包里的 icns。
---

# 应用图标的底色和字母

项目根目录是本文件所在目录的 `../..`。导出命令和资源目录见 [图标与设计资源](../../docs/ASSETS.md)。安装到「应用程序」见 [源码构建与本机安装](../arc-replica-development/references/source-installation.md)。本文件只规定怎样改 Dock 里这一个图标的颜色。

底色和字母色以 [AppIcon.json](../../source/Sources/ArcReplicaDesign/Resources/Icons/AppIcon.json) 为准，不要在技能或导出代码里再抄一份 RGB。

## 只改这一份

- `gradientStart` 和 `gradientEnd` 是圆角底的两段渐变。用户说「再亮再深」时，提高绿色通道的亮度，并把红、蓝拉得离绿色更远，让颜色更饱和。不要把整块改暗，也不要只把浅端提亮、深端保持发灰。
- `strokeColor` 是字母 A 的颜色。两条笔画共用这一个字段。
- [AppIconArtwork](../../source/Sources/ArcReplicaDesign/Icons/AppIconArtwork.swift) 的 AppKit 绘制和 SVG 导出都读 `strokeColor`。PNG、PDF 和 iconset 走绘制函数，SVG 单独拼字符串。改颜色时两处都要继续读这个字段，不要在其中一处写死白色或红色。
- 圆角、线宽和点坐标不是颜色。用户没要求改形状时不要动。

举一反三只覆盖这一份应用图标的底和字母。侧栏网站图标、收藏格、Space 圆点或行星、控件符号和「更改图标」面板都是别的图，不要跟着改色。

## 设计检查跟着颜色走

[ArcDesignChecks](../../source/Tests/ArcReplicaDesignChecks/main.swift) 在 1024 画布的水平中线上采样。这一行上下翻转后仍是同一行。背景点在笔画之外：左缘、字母内部、右缘。字母点在两条腿的中心线上，线宽足够，中心像素是笔画色而不是和底色的混合。笔画几何没变就不要挪这些点；几何变了，按当前点坐标重算中心线。

阈值按新颜色留出余量。背景要能看出比红、蓝更亮的绿；字母要能看出红。不要把某一次测量到的分量写死成相等比较。

SVG 检查里的 `rgb(…)` 必须和 `strokeColor` 用同一套换算：每个分量乘 255，再 `rounded()`。改了字母色却留着旧的 `rgb` 字符串，检查会在下次运行时失败。不要再接受 `stroke="white"`。

## 何时停、何时才进 Dock

用户说不要编译或不要打包，或者只要求改颜色时：改完 JSON、共用的 `strokeColor` 和上述检查就停。不要运行 `make build`、`make assets` 或 `make design-checks`，也不要改已经签名的 `.app`。

用户明确要在 Dock 里看到新图标时，才按源码安装替换 `/Applications/Arc Replica.app`。装好后读取安装包里的 `AppIcon.icns`，在同一类背景点和字母点上确认颜色，再用 `lsregister -f` 登记该包并 `killall Dock`。不要只改构建目录，也不要手改已签名包里的 icns 当作源文件。没安装就不要说 Dock 已经换成新颜色。
