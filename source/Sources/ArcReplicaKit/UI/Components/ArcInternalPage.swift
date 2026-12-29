import AppKit
import ArcReplicaCore
import Foundation

/// Stand-in document for `arc://` addresses. Arc served those pages from its own backend, so
/// nothing answers them once the service is gone; the replica renders a local page that states
/// what the address maps to and keeps the sibling `arc://` links reachable while offline.
enum ArcInternalPage {
    static func html(_ destination: ArcInternalScheme.Destination) -> String {
        let title = heading(destination)
        let body = detail(destination)
        let links =
            ArcInternalScheme.allDestinations
            .map {
                "<li><a href=\"\(ArcInternalScheme.address(for: $0))\">\(heading($0))</a></li>"
            }
            .joined()
        return """
            <!doctype html>
            <html lang="zh-Hans"><head><meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>\(TextConversions.escapeHTML(title))</title>
            <style>
              :root { color-scheme: light dark; }
              body { margin: 0; padding: 48px 40px; font: 15px/1.6 -apple-system, "Helvetica Neue", sans-serif; }
              h1 { margin: 0 0 8px; font-size: 24px; letter-spacing: -.01em; }
              p { margin: 0 0 24px; opacity: .72; max-width: 46em; }
              code { font: 12px ui-monospace, Menlo, monospace; opacity: .6; }
              ul { margin: 0; padding-left: 18px; opacity: .8; }
              a { color: inherit; }
              @media (prefers-color-scheme: dark) { body { background: #1c1c1e; color: #f2f2f7; } }
            </style></head>
            <body>
            <h1>\(TextConversions.escapeHTML(title))</h1>
            <p>\(TextConversions.escapeHTML(body))</p>
            <p><code>\(TextConversions.escapeHTML(ArcInternalScheme.address(for: destination)))</code></p>
            <ul>\(links)</ul>
            </body></html>
            """
    }

    private static func heading(_ destination: ArcInternalScheme.Destination) -> String {
        switch destination {
        case .passwords(let query):
            guard let query else { return "密码" }
            return "密码 · \(query)"
        case .extensions: return "扩展"
        case .downloads: return "下载"
        case .history: return "历史"
        case .archive: return "归档"
        case .settings: return "设置"
        case .searchEngines: return "搜索引擎"
        case .shortcuts: return "快捷键"
        case .notes: return "笔记"
        case .files: return "文件"
        case .canvas: return "画布"
        case .unmapped(let address):
            let name = URL(string: address)?.host ?? ""
            return name.isEmpty ? "Arc 页面" : "Arc 页面 · \(name)"
        }
    }

    private static func detail(_ destination: ArcInternalScheme.Destination) -> String {
        switch destination {
        case .passwords:
            "此地址原本由 Arc 服务端渲染。复刻版把同样的条目放在资料库的「密码」页，可用下方其它 arc:// 地址继续跳转。"
        case .extensions:
            "复刻版用系统 WebExtension 运行扩展，安装与启用在设置的「扩展」区域管理。"
        case .downloads:
            "下载记录在资料库的「下载」页查看。"
        case .history:
            "访问历史在资料库的「历史」页查看，已导入的原 Arc 历史也在其中。"
        case .archive:
            "归档条目在资料库的「归档」页查看。"
        case .settings:
            "复刻版设置位于资料库的「设置」页。"
        case .searchEngines:
            "默认搜索引擎和站点搜索在资料库的「设置」页管理。输入关键词后按 Tab 进入该站搜索。"
        case .shortcuts:
            "快捷键覆盖写在设置页，并与原版 StorableKeyBindings 的 userOverrides 使用同一结构。"
        case .notes:
            "本地笔记在资料库的「笔记」页。这不是原版 Easel 画布。"
        case .files:
            "资料库的「文件」页列出当前 Profile 的下载目录，不读取其他用户目录。"
        case .canvas:
            "本地画布在资料库的「画布」页。它不读取原版 Easel 的云端正文。"
        case .unmapped:
            "这个 arc:// 地址没有对应的复刻版页面。原版由 Arc 服务端渲染，这里保留地址并列出可用的本地页面。"
        }
    }
}
