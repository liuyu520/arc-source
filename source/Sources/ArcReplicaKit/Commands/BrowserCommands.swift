import AppKit
import ArcReplicaCore
import ArcReplicaDesign

enum BrowserCommandID: String, CaseIterable {
    case newTab, address, reload, reloadFromOrigin, stopLoading, back, forward, toggleSidebar, split, library, settings, find
    case findNext, findPrevious, findInSpace
    case zoomIn, zoomOut, zoomReset, printPage, restore, closeTab, closeWindow, nextTab, littleArc
    case toggleWebInspector
    case newSpace, newFolder, pinTab, pinTodayTab, favoriteTab, todayTab, clearToday, history, downloads, tabActivity
    case copyLink, editAddress, copyMarkdownLink, pageQR, tools, toggleSplitOrientation, changeTabIcon, renameTab,
        resetPinned, deleteTab, splitWithTab, muteTab, toggleTabTag, toggleKeepActive
    case websiteAutomation, setCookies, fillPassword, systemFillPassword, passwords
    case privateWindow, clearBrowsingData, capturePage, savePageSnapshot, annotateSnapshot
    case tidyTitles, summarizePage, translateSelection, focusPlaying, toggleMiniPlayer
    case refreshLiveFolders, newNote, showTray, importBookmarks, defaultBrowser
    case adjustTabVolume, askPage, captureRegion, newCanvas
}

struct BrowserShortcut {
    var key: String
    var modifiers: NSEvent.ModifierFlags = .command
    func matches(_ event: NSEvent) -> Bool {
        // Caps Lock, Function and the numeric pad can ride along on a normal ⌘S.
        let relevant: NSEvent.ModifierFlags = [.command, .shift, .option, .control]
        guard event.type == .keyDown,
            event.modifierFlags.intersection(relevant) == modifiers.intersection(relevant),
            key.count == 1, let typed = event.charactersIgnoringModifiers, typed.count == 1
        else { return false }
        return typed.caseInsensitiveCompare(key) == .orderedSame
    }

    var display: String {
        guard !key.isEmpty else { return "" }
        let flags = [(NSEvent.ModifierFlags.control, "⌃"), (.option, "⌥"), (.shift, "⇧"), (.command, "⌘")]
        return flags.filter { modifiers.contains($0.0) }.map(\.1).joined()
            + (key == "\t" ? "Tab" : key.uppercased())
    }
}

/// The symbol shows the current state. The title describes what a click will do.
struct MenuCommandLabel {
    let title: String
    let image: NSImage?

    init(_ title: String) {
        self.title = title
        image = nil
    }

    @MainActor init(
        isOn: Bool, off: (title: String, symbol: String), on: (title: String, symbol: String),
        configuration: NSImage.SymbolConfiguration? = nil
    ) {
        let current = isOn ? on : off
        title = current.title
        let tint: NSColor = isOn ? .controlAccentColor : .secondaryLabelColor
        let palette = NSImage.SymbolConfiguration(paletteColors: [tint])
        image = NSImage(systemSymbolName: current.symbol, accessibilityDescription: isOn ? "已开启" : "已关闭")?
            .withSymbolConfiguration(configuration?.applying(palette) ?? palette)
        image?.isTemplate = false
    }
}

struct BrowserCommandDefinition: Identifiable {
    enum Section: CaseIterable { case application, file, passwords, view, browser }
    let id: BrowserCommandID
    let title: String
    let keywords: String
    let icon: BrowserSymbol
    let section: Section?
    let shortcut: BrowserShortcut
    let nativeActionID: String?
    let inPalette: Bool
    /// Opens its own surface, or moves the tab back to Today. Page menus draw these as chips.
    let featuredMenu: Bool

    @MainActor func menuLabel(for tab: BrowserTab?, in state: BrowserState) -> MenuCommandLabel {
        guard let tab else { return MenuCommandLabel(title) }
        switch id {
        case .pinTodayTab: return MenuCommandLabel(BrowserCommands.definition(.pinTab).title)
        case .todayTab where tab.location == .pinned: return MenuCommandLabel("取消固定并移到 Today")
        case .todayTab where tab.location == .favorite: return MenuCommandLabel("取消收藏并移到 Today")
        case .muteTab:
            return MenuCommandLabel(
                isOn: tab.isMuted, off: ("静音标签", "speaker.wave.2"), on: ("取消静音标签", icon.rawValue))
        case .toggleKeepActive:
            return MenuCommandLabel(
                isOn: tab.isKeptActive, off: (title, "bolt"), on: ("取消保持Active", "bolt.fill"))
        case .toggleTabTag:
            return MenuCommandLabel(
                isOn: tab.isTagged, off: ("添加 Tag", "tag"), on: ("移除 Tag", icon.rawValue))
        case .closeTab: return MenuCommandLabel(tab.location == .today ? "归档标签" : "关闭页面")
        case .toggleSplitOrientation:
            let sideBySide = state.activeSplitGroup?.horizontal ?? state.splitVertical
            let layout = sideBySide ? "上下排列" : "左右排列"
            return MenuCommandLabel(state.secondaryTabID == nil ? "下次分屏改为\(layout)" : "分屏改为\(layout)")
        default: return MenuCommandLabel(title)
        }
    }

    @MainActor func menuItem(
        in state: BrowserState, target: AnyObject, action: Selector, tab: BrowserTab? = nil,
        featured: Bool = false
    ) -> NSMenuItem {
        let shortcut = effectiveShortcut(in: state)
        let label = menuLabel(for: tab, in: state)
        let item = NSMenuItem(title: label.title, action: action, keyEquivalent: shortcut.key)
        item.image = label.image
        item.target = target
        item.identifier = NSUserInterfaceItemIdentifier(id.rawValue)
        item.keyEquivalentModifierMask = shortcut.modifiers
        // The menu bar calls this without `featured`, so a command that also lives under 浏览 stays a system row.
        if featured {
            item.view = FeaturedMenuRow(title: item.title, symbolName: icon.rawValue, shortcut: shortcut.display)
        }
        return item
    }

    func effectiveShortcut(in state: BrowserState) -> BrowserShortcut {
        let identifiers = [nativeActionID, id.rawValue].compactMap { $0 }
        let sources = [
            state.replicaKeyBindings?["userOverrides"].array ?? [],
            state.arcImport?.rawDocuments["StorableKeyBindings.json"]?["userOverrides"].array ?? [],
        ]
        guard let override = sources.lazy.compactMap({ overrides in
            overrides.first { entry in
                identifiers.contains(entry["action"]["identifier"].string ?? "")
            }
        }).first
        else { return shortcut }
        if override["state"].object.keys.contains("unset") { return BrowserShortcut(key: "") }
        func find(_ value: JSONValue) -> JSONValue? {
            if value["keyEquivalent"].string != nil { return value }
            for nested in value.object.values { if let result = find(nested) { return result } }
            return nil
        }
        guard let raw = find(override["state"]), let key = raw["keyEquivalent"].string,
            let flags = raw["deviceIndependentModifierFlags"].double, flags.isFinite, flags >= 0,
            let mask = UInt(exactly: flags)
        else { return shortcut }
        return BrowserShortcut(key: key, modifiers: NSEvent.ModifierFlags(rawValue: mask))
    }
}

extension NSMenuItem {
    var browserCommand: BrowserCommandID? { identifier.flatMap { BrowserCommandID(rawValue: $0.rawValue) } }
}

/// Tinted chip for page-menu rows that open a surface or move a tab to Today.
/// Plain rows keep the system highlight; this view draws its own rounded one.
final class FeaturedMenuRow: NSView {
    private let rowTitle: String
    private let symbolName: String
    let shortcut: String
    private static let iconSide: CGFloat = 14

    init(title: String, symbolName: String, shortcut: String) {
        rowTitle = title
        self.symbolName = symbolName
        self.shortcut = shortcut
        super.init(frame: NSRect(x: 0, y: 0, width: Self.fittingWidth(title: title, shortcut: shortcut), height: 28))
        autoresizingMask = [.width]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override var isOpaque: Bool { false }

    /// The menu window is not key while it is tracking a click that started on the toolbar.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// AppKit delivers the click to this view and does not send the menu item action.
    /// The same row draws 网址二维码, 网站自动化, and every「移到 Today」title.
    override func mouseUp(with event: NSEvent) {
        guard let item = enclosingMenuItem, item.isEnabled, let menu = item.menu else { return }
        guard bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        let index = menu.index(of: item)
        guard index >= 0 else { return }
        // End tracking before performing, or a later system click can run the command twice.
        // 网址二维码 toggles off on the second run, which looks like the click did nothing.
        menu.cancelTracking()
        menu.performActionForItem(at: index)
    }

    private static var titleFont: NSFont {
        NSFont.systemFont(ofSize: NSFont.menuFont(ofSize: 0).pointSize, weight: .medium)
    }
    private static var shortcutFont: NSFont { NSFont.menuFont(ofSize: 0) }

    private static func fittingWidth(title: String, shortcut: String) -> CGFloat {
        let titleWidth = ceil((title as NSString).size(withAttributes: [.font: titleFont]).width)
        let shortcutWidth =
            shortcut.isEmpty
            ? 0 : ceil((shortcut as NSString).size(withAttributes: [.font: shortcutFont]).width) + 14
        return 5 + 10 + iconSide + 8 + titleWidth + shortcutWidth + 10 + 5
    }

    override func draw(_ dirtyRect: NSRect) {
        let enabled = enclosingMenuItem?.isEnabled ?? false
        let highlighted = enabled && enclosingMenuItem?.isHighlighted == true
        let chip = bounds.insetBy(dx: 5, dy: 3)
        let path = NSBezierPath(roundedRect: chip, xRadius: 6, yRadius: 6)
        if highlighted {
            NSColor.controlAccentColor.setFill()
            path.fill()
        } else if enabled {
            NSColor.controlAccentColor.withAlphaComponent(0.14).setFill()
            path.fill()
        }

        let textColor: NSColor =
            highlighted ? .selectedMenuItemTextColor : (enabled ? .labelColor : .tertiaryLabelColor)
        let iconColor: NSColor =
            highlighted ? .selectedMenuItemTextColor : (enabled ? .controlAccentColor : .tertiaryLabelColor)
        let shortcutColor: NSColor =
            highlighted ? NSColor.selectedMenuItemTextColor.withAlphaComponent(0.85) : .tertiaryLabelColor

        let iconRect = NSRect(
            x: chip.minX + 10, y: chip.midY - Self.iconSide / 2, width: Self.iconSide, height: Self.iconSide)
        let configuration = NSImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [iconColor]))
        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(configuration)
        {
            image.draw(in: iconRect)
        }

        let shortcutSize =
            shortcut.isEmpty
            ? .zero : (shortcut as NSString).size(withAttributes: [.font: Self.shortcutFont])
        let shortcutX = chip.maxX - 10 - shortcutSize.width
        let titleX = iconRect.maxX + 8
        let titleWidth = max(0, (shortcut.isEmpty ? chip.maxX - 10 : shortcutX - 8) - titleX)
        let titleSize = (rowTitle as NSString).size(withAttributes: [.font: Self.titleFont])
        let titleRect = NSRect(
            x: titleX, y: chip.midY - titleSize.height / 2, width: titleWidth, height: titleSize.height)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byTruncatingTail
        (rowTitle as NSString).draw(
            in: titleRect,
            withAttributes: [
                .font: Self.titleFont, .foregroundColor: textColor, .paragraphStyle: paragraph,
            ])
        if !shortcut.isEmpty {
            let shortcutRect = NSRect(
                x: shortcutX, y: chip.midY - shortcutSize.height / 2, width: shortcutSize.width,
                height: shortcutSize.height)
            (shortcut as NSString).draw(
                in: shortcutRect,
                withAttributes: [.font: Self.shortcutFont, .foregroundColor: shortcutColor])
        }
    }
}

/// WebKit's page menu mixes navigation with rows that open another surface.
/// Only the latter become chips. Titles stay whatever WebKit localized.
@MainActor
enum WebContextMenuChrome {
    /// Opens Web Inspector. The same identifier is used for a link, an image, selected text, and an editor.
    static let inspectElement = "WKMenuItemIdentifierInspectElement"

    static func addSelectionCopy(to menu: NSMenu, for page: NSView) {
        let copy = BrowserCommands.copySelection
        let action = Selector(copy.action)
        guard let link = menu.items.firstIndex(where: { $0.identifier?.rawValue == "WKMenuItemIdentifierCopyLink" }),
            !menu.items.contains(where: { $0.identifier?.rawValue == "WKMenuItemIdentifierCopy" || $0.action == action }),
            // WebKit advertises RTF to Services for a text selection, including plain link text.
            page.validRequestor(forSendType: .rtf, returnType: nil) as? NSView === page
        else { return }

        let item = NSMenuItem(title: copy.title, action: action, keyEquivalent: "")
        item.target = page
        item.image = NSImage(systemSymbolName: BrowserSymbol.copy.rawValue, accessibilityDescription: copy.title)
        menu.insertItem(item, at: link)
    }

    static func distinguishTools(in menu: NSMenu, state: BrowserState?) {
        for item in menu.items {
            if let submenu = item.submenu {
                distinguishTools(in: submenu, state: state)
                // A custom view would eat the click that opens this submenu.
                continue
            }
            let id = item.identifier?.rawValue == inspectElement
                ? BrowserCommandID.toggleWebInspector : item.browserCommand
            guard item.state == .off, let id else { continue }
            let command = BrowserCommands.definition(id)
            guard command.featuredMenu else { continue }
            let shortcut: BrowserShortcut
            if id == .toggleWebInspector {
                shortcut = state.map(command.effectiveShortcut(in:)) ?? command.shortcut
            } else {
                shortcut = BrowserShortcut(key: item.keyEquivalent, modifiers: item.keyEquivalentModifierMask)
            }
            // Keep WebKit's localized title, target and hit-tested element when this row is clicked.
            item.view = FeaturedMenuRow(
                title: item.title, symbolName: command.icon.rawValue, shortcut: shortcut.display)
        }
    }
}

@MainActor enum BrowserCommands {
    static let copySelection = (title: "复制", action: "copy:", key: "c")
    static let passwordMenuTitle = "填充pass"
    static let linkCommands: [BrowserCommandID] = [.copyLink, .copyMarkdownLink, .pageQR]

    static func locationCommands(for tab: BrowserTab) -> [BrowserCommandID] {
        switch tab.location {
        case .today: return [.pinTodayTab, .favoriteTab]
        case .pinned: return [.todayTab, .favoriteTab]
        case .favorite: return [.pinTab, .todayTab]
        }
    }

    private static func item(
        _ id: BrowserCommandID, _ title: String, _ keywords: String, _ icon: BrowserSymbol,
        _ section: BrowserCommandDefinition.Section? = nil, _ key: String = "",
        _ flags: NSEvent.ModifierFlags = .command,
        native: String? = nil, palette: Bool = false, featured: Bool = false
    ) -> BrowserCommandDefinition {
        BrowserCommandDefinition(
            id: id, title: title, keywords: keywords, icon: icon, section: section,
            shortcut: BrowserShortcut(key: key, modifiers: flags), nativeActionID: native, inPalette: palette,
            featuredMenu: featured)
    }
    static let definitions: [BrowserCommandDefinition] = [
        item(
            .settings, "设置…",
            "Settings Boost CSS 密码 自动填充 通行密钥 钥匙串 Passwords Passkeys 自动归档 Archive tabs after 与原版 Arc 实时同步 Arc Sync", .settings,
            .application, ",", palette: true),
        item(.newTab, "新标签页", "New Tab", .add, .file, "t", native: "newTab"),
        item(.littleArc, "新建 Little Arc 标签页", "Little Arc 小窗", .singlePane, .file, "n",
             [.command, .option], palette: true),
        item(.newSpace, "新建 Space", "New Space", .spaces, .file, palette: true),
        item(.newFolder, "新建文件夹", "New Folder", .newFolder, .file, palette: true),
        item(.closeTab, "关闭标签", "Close Tab", .close, .file, "w", native: "closeTab"),
        item(.restore, "恢复最近归档", "Restore Archive", .archive, .file, "t", [.command, .shift]),
        item(.printPage, "打印…", "Print Page", .singlePane, .file, "p"),
        item(
            .closeWindow, "关闭窗口", "Close Window", .singlePane, .file, "W", [.command, .shift],
            native: "closeWindow"),
        item(.toggleSidebar, "显示/隐藏侧边栏", "Toggle Sidebar", .sidebar, .view, "s", native: "toggleSidebar"),
        item(
            .split, "分屏", "Split View", .splitHorizontal, .view, "=", [.control, .shift],
            native: "addSplitView", palette: true),
        item(.library, "资料库", "View Archive", .archive, .view, "y", palette: true),
        item(.zoomIn, "放大网页", "Zoom In", .add, .view, "+"),
        item(.zoomOut, "缩小网页", "Zoom Out", .singlePane, .view, "-"),
        item(.zoomReset, "实际大小", "Actual Size", .singlePane, .view, "0"),
        item(
            .toggleWebInspector, "显示/隐藏网页检查器", "检查元素 Inspect Element Web Inspector DevTools 开发者工具",
            .webInspector, .view, "i", [.option, .command], native: "toggleDevTools", palette: true, featured: true),
        item(.address, "地址栏", "Focus Address", .search, .browser, "l", native: "focusURLBar"),
        item(.reload, "重新载入", "Reload", .reload, .browser, "r", native: "reload"),
        item(.reloadFromOrigin, "从源站重新载入", "强制刷新 Hard Reload Bypass Cache", .reload, .browser, "r",
             [.command, .shift], palette: true),
        item(.back, "后退", "Go Back", .back, .browser, "[", native: "goBack"),
        item(.forward, "前进", "Go Forward", .forward, .browser, "]", native: "goForward"),
        item(.find, "页面内查找", "Find in Page", .search, .browser, "f", native: "findInPage"),
        item(.findNext, "查找下一个", "Find Next", .down, .browser, "g"),
        item(.findPrevious, "查找上一个", "Find Previous", .up, .browser, "g", [.command, .shift]),
        item(.findInSpace, "在当前 Space 的已加载标签中查找", "Find in Tabs 跨标签搜索", .search, .browser,
             "f", [.command, .shift], palette: true),
        item(
            .fillPassword, "填入已保存的密码",
            "\(passwordMenuTitle) 自动填充 密码 AutoFill Passwords Focus Login Field", .key,
            .passwords, "\\", [.command, .shift],
            native: "fillPassword", palette: true),
        item(
            .systemFillPassword, "从 Mac「密码」填入…",
            "\(passwordMenuTitle) 系统 钥匙串 钥匙串访问 iCloud Keychain 填充", .secure,
            .passwords, "\\", [.command, .shift, .option],
            native: "systemFillPassword"),
        item(.passwords, "密码库…", "Passwords Vault 密码 生成器", .key, .passwords, palette: true),
        item(.nextTab, "下一个标签", "Next Tab", .forward, .browser, "\t", .control),
        item(.history, "浏览历史", "History", .history, .browser, palette: true),
        item(.downloads, "下载", "Downloads", .archive, .browser),
        item(.tabActivity, "任务管理器", "标签页活动 休眠 回收 保活 Task Manager", .focus, .browser, palette: true),
        item(.pinTab, "固定标签", "Pin Tab", .pin, palette: true),
        item(.pinTodayTab, "固定当前 Today 标签", "Pin Today Tab", .pin, .browser, "d"),
        item(.favoriteTab, "添加到 Favorites", "Favorite Tab", .favorite, palette: true),
        item(.todayTab, "移到 Today", "Move to Today", .globe, featured: true),
        item(.clearToday, "清空 Today", "Clear Today", .trash, palette: true),
        item(.copyLink, "复制链接", "Copy Link", .openExternal),
        item(.editAddress, "编辑地址", "Edit URL 修改当前网址", .note, palette: true),
        item(
            .copyMarkdownLink, "复制为 Markdown 链接", "Copy link as Markdown 标题 网址",
            .openExternal, palette: true),
        item(.pageQR, "网址二维码", "QR Code 二维码 生成当前网址", .qrCode, palette: true, featured: true),
        item(
            .tools, "工具", "二维码 生成 QR Code URL 编码 解码 HTML 转义 反转义 Encode Decode Escape Unescape Tools",
            .tools, palette: true, featured: true),
        item(
            .websiteAutomation, "网站自动化",
            "编排 步骤 自动填写 输入框 固定文本 点击 按钮 等待 执行 cURL 请求 Cookie Website Automation Autofill", .sparkle, palette: true,
            featured: true),
        item(
            .setCookies, "设置 Cookie…",
            "Cookie 存储 浏览器 身份 登录 Set Browser Cookies newpalmlightmeskey", .settings, palette: true,
            featured: true),
        item(.toggleSplitOrientation, "横向 / 纵向分屏", "Split Orientation", .splitHorizontal),
        item(.changeTabIcon, "更改图标…", "Change Icon Emoji 表情", .sparkle, palette: true, featured: true),
        item(.toggleKeepActive, "保持Active", "Keep Tab Active 常驻标签 保持活跃", .focus),
        item(.toggleTabTag, "切换 Tab 标记", "Tag Untag 标记 高亮", .tag, palette: true),
        item(.renameTab, "重命名", "Rename Tab", .settings),
        item(.resetPinned, "回到固定的网址", "Reset Pinned Tab", .pin),
        item(.deleteTab, "删除固定标签", "Remove Tab", .trash),
        item(.splitWithTab, "在分屏中打开", "Open in Split", .splitHorizontal),
        item(.muteTab, "静音 / 取消静音标签", "Mute Tab 声音 Audio", .muted, palette: true),
        item(.stopLoading, "停止载入", "Stop Loading", .close),
        item(.privateWindow, "私密窗口", "Private Incognito 无痕", .incognito, .file, "n", [.command, .shift], palette: true),
        item(
            .clearBrowsingData, "清除浏览数据…", "Clear Browsing Data 历史 Cookie 缓存", .trash, .browser,
            palette: true),
        item(.capturePage, "复制页面截图", "Screenshot Capture 截图", .camera, .browser, palette: true),
        item(.savePageSnapshot, "保存页面截图…", "Save Screenshot 截图", .camera, palette: true),
        item(.annotateSnapshot, "标注页面截图", "Annotate Screenshot 标注", .camera, palette: true),
        item(.tidyTitles, "整理未固定标签标题", "Tidy Titles 标题", .sparkle, .browser, palette: true),
        item(.summarizePage, "页面摘要", "Summarize 摘要", .note, .browser, palette: true),
        item(.translateSelection, "翻译选中文本", "Translate 翻译", .translate, .browser, palette: true),
        item(.focusPlaying, "跳到正在播放的标签", "Now Playing 播放", .playing, .browser, palette: true),
        item(.toggleMiniPlayer, "迷你播放条", "Mini Player 播放", .playing, palette: true),
        item(.refreshLiveFolders, "更新实时文件夹", "Live Folder 历史", .folder, palette: true),
        item(.newNote, "新建笔记", "Note 笔记", .note, palette: true),
        item(.showTray, "显示暂存栏", "App Tray 暂存", .tray, palette: true),
        item(.importBookmarks, "导入书签…", "Import Bookmarks Safari Chrome", .archive, palette: true),
        item(.defaultBrowser, "设为默认浏览器…", "Default Browser", .globe, palette: true),
        item(.adjustTabVolume, "调整标签音量…", "Adjust Tab Volume 音量", .playing, .browser, palette: true,
             featured: true),
        item(.askPage, "询问这一页…", "Ask Page 问答 摘要", .note, .browser, palette: true),
        item(.captureRegion, "局部截图", "Crop Screenshot 局部", .camera, palette: true),
        item(.newCanvas, "新建画布", "Easel Canvas 画布", .easel, palette: true),
    ]
    private static let byID = Dictionary(uniqueKeysWithValues: definitions.map { ($0.id, $0) })
    static func definition(_ id: BrowserCommandID) -> BrowserCommandDefinition { byID[id]! }
}

@MainActor extension BrowserSession {
    /// The toolbar and menu bar must act on the same page, even when it isn't a sidebar tab.
    func pageAction(_ id: BrowserCommandID) -> (enabled: Bool, perform: () -> Void)? {
        switch id {
        case .back: return (canBack, goBack)
        case .forward: return (canForward, goForward)
        case .stopLoading: return (loading, stopLoading)
        case .reload, .reloadFromOrigin:
            let fromOrigin = id == .reloadFromOrigin
            let enabled = (!fromOrigin || self is WebController) && (url != nil || failure != nil)
            return (enabled, { self.reload(fromOrigin: fromOrigin) })
        case .zoomIn: return (true, { self.pageZoom = min(3, self.pageZoom + 0.1) })
        case .zoomOut: return (true, { self.pageZoom = max(0.3, self.pageZoom - 0.1) })
        case .zoomReset: return (true, { self.pageZoom = 1 })
        case .printPage: return (url != nil, printPage)
        default: return nil
        }
    }
}

@MainActor struct BrowserCommandHost {
    var revealMainWindow: () -> Void = {}
    var openLittleWindow: () -> Void = {}
    var closeWindow: () -> Void = {}
    var hasAuxiliaryWindow: () -> Bool = { false }
    var closeAuxiliaryWindow: () -> Bool = { false }
    var openPrivateWindow: () -> Void = {}
}

@MainActor extension BrowserStore {
    var passwordController: WebController? {
        guard let window = NSApp.keyWindow, window.attachedSheet == nil, library == nil else { return nil }
        return commandPage(in: window)
    }
    private func commandPage(in window: NSWindow, includingInspector: Bool = false) -> WebController? {
        if let page = WebController.focused(in: window, includingInspector: includingInspector) {
            return page.store === self && (peek == nil || page.transient) ? page : nil
        }
        guard peek == nil, let page = cachedActiveController as? WebController,
            page.web.window === window, !page.web.isHiddenOrHasHiddenAncestor
        else { return nil }
        return page
    }
    private var webInspector: WebInspector? {
        guard let window = NSApp.keyWindow, window.attachedSheet == nil else { return nil }
        if let detached = WebInspector(detachedIn: window) { return detached }
        // A Little window's address field or Peek's controls can own focus instead of its web view.
        let transient = transientControllers.values.lazy.compactMap { $0.value as? WebController }
        let page = commandPage(in: window, includingInspector: true)
            ?? transient.first {
                $0.web.window === window && !$0.web.isHiddenOrHasHiddenAncestor
                    && ($0.renderView as? PageSurfaceView)?.isParked != true
            }
        return page.flatMap { WebInspector(for: $0.web) }
    }
    func commandHelp(_ id: BrowserCommandID) -> String {
        let command = BrowserCommands.definition(id)
        let shortcut = command.effectiveShortcut(in: state).display
        return shortcut.isEmpty ? command.title : command.title + " · " + shortcut
    }
    private func commandTab(_ target: UUID?) -> BrowserTab? {
        if let target { return tab(target) }
        return selectedTab
    }
    func canPerform(_ id: BrowserCommandID, target: UUID? = nil) -> Bool {
        guard !isDisposed, !isShuttingDown, !isApplyingConfiguration else { return false }
        let tab = commandTab(target)
        switch id {
        case .back: return cachedActiveController?.canBack == true
        case .forward: return cachedActiveController?.canForward == true
        case .find, .findInSpace: return cachedActiveController?.supportsFind == true
        case .findNext, .findPrevious:
            return !pageFind.acrossTabs && cachedActiveController?.supportsFind == true
                && cachedActiveController?.findMemory.query.isEmpty == false
        case .toggleWebInspector: return webInspector != nil
        case .reloadFromOrigin: return cachedActiveController is WebController
        case .stopLoading: return cachedActiveController?.loading == true
        case .restore: return !state.archive.isEmpty
        case .nextTab: return !visibleTabs.isEmpty
        case .closeTab: return tab != nil || (target == nil && commandHost.hasAuxiliaryWindow())
        case .clearToday: return visibleTabs.contains { $0.location == .today }
        case .pinTodayTab: return tab?.location == .today
        case .resetPinned: return tab?.pinnedURL != nil
        case .changeTabIcon: return tab.map { $0.location != .today } ?? false
        case .editAddress: return tab != nil && tab?.id == selectedTab?.id
        case .websiteAutomation:
            guard let page = activeWebController(), page.id == tab?.id else { return false }
            return page.websiteAutomationAddress != nil && websiteRecording == nil
        case .setCookies:
            guard let page = activeWebController(), page.id == tab?.id else { return false }
            return page.cookieEditorAddress != nil
        case .splitWithTab: return tab != nil && tab?.id != selectedTab?.id
        case .reload, .zoomIn, .zoomOut, .zoomReset, .printPage, .pinTab, .favoriteTab, .todayTab, .copyLink,
            .renameTab, .deleteTab, .muteTab, .adjustTabVolume, .toggleTabTag, .toggleKeepActive:
            return tab != nil
        case .copyMarkdownLink:
            guard let tab, !tab.url.isEmpty else { return false }
            return MarkdownLink.isRepresentable(title: tab.title, url: tab.url)
        case .pageQR:
            guard let url = tab?.url, !url.isEmpty else { return false }
            return Data(url.utf8).count <= PageQRCode.maximumBytes
        case .fillPassword, .systemFillPassword: return passwordController != nil
        case .capturePage, .savePageSnapshot, .annotateSnapshot, .summarizePage, .translateSelection,
            .askPage, .captureRegion:
            return activeWebController() != nil
        case .focusPlaying: return !playingTabIDs.isEmpty
        case .refreshLiveFolders: return !(state.liveFolderRules ?? []).isEmpty
        case .tidyTitles: return visibleTabs.contains { $0.location == .today && $0.customTitle == nil }
        default: return true
        }
    }
    /// One press must leave the control where the user put it. Zoom and tab
    /// switching stay repeatable; these flip on every extra keydown.
    static func flapsOnKeyRepeat(_ id: BrowserCommandID) -> Bool {
        switch id {
        case .toggleSidebar, .split, .toggleSplitOrientation, .toggleTabTag, .toggleKeepActive, .muteTab, .toggleMiniPlayer,
            .toggleWebInspector:
            return true
        default:
            return false
        }
    }

    /// True only while AppKit is resending the shortcut that owns this command.
    /// A click, a timer, or a different held key must not be treated as a repeat.
    private func repeatedShortcut(_ id: BrowserCommandID) -> Bool {
        guard Self.flapsOnKeyRepeat(id), let event = NSApp.currentEvent, event.type == .keyDown,
            event.isARepeat
        else { return false }
        return BrowserCommands.definition(id).effectiveShortcut(in: state).matches(event)
    }

    @discardableResult func perform(_ id: BrowserCommandID, target: UUID? = nil) -> Bool {
        guard canPerform(id, target: target), !repeatedShortcut(id) else { return false }
        CrashLog.note("command \(id.rawValue)")
        if id != .pageQR, pageQR != nil { pageQR = nil }
        let tab = commandTab(target)
        switch id {
        case .newTab:
            palette = .newTab
            commandHost.revealMainWindow()
        case .address: palette = .navigate
        case .editAddress: if let tab { palette = .editAddress(tabID: tab.id) }
        case .reload, .reloadFromOrigin, .stopLoading, .back, .forward,
            .zoomIn, .zoomOut, .zoomReset, .printPage:
            activeController?.pageAction(id)?.perform()
        case .toggleSidebar: change { $0.sidebarVisible.toggle() }
        case .split: split()
        case .library: library = .archive
        case .settings: library = .settings
        case .history: library = .history
        case .downloads: library = .downloads
        case .tabActivity: library = .activity
        case .find, .findInSpace: pageFind.open(acrossTabs: id == .findInSpace)
        case .findNext, .findPrevious: pageFind.move(backward: id == .findPrevious)
        case .toggleWebInspector: webInspector?.toggle()
        case .websiteAutomation:
            guard let page = activeWebController(), let address = page.websiteAutomationAddress else { return false }
            websiteAutomation = WebsiteAutomationTarget(
                page: page, address: address, original: page.websiteFillRule(at: address))
        case .setCookies:
            guard let page = activeWebController(), let address = page.cookieEditorAddress else { return false }
            cookieEditor = CookieEditorTarget(page: page, address: address)
        case .fillPassword:
            guard palette == nil, passwordController != nil else { return false }
            suggestCredentialFill()
        case .systemFillPassword:
            guard palette == nil, let page = passwordController else { return false }
            Task { await page.chooseSystemPassword() }
        case .passwords: library = .passwords
        case .restore: if let item = state.archive.first { change { $0.restore(item.id) } }
        case .closeWindow: commandHost.closeWindow()
        case .closeTab:
            if target == nil, commandHost.closeAuxiliaryWindow() { return true }
            if let tab { close(tab.id) }
        case .nextTab:
            let tabs = visibleTabs
            let position = tabs.firstIndex { $0.id == selectedTab?.id } ?? -1
            select(tabs[(position + 1) % tabs.count].id)
        case .littleArc: commandHost.openLittleWindow()
        case .newSpace: addSpace()
        case .newFolder: addFolder()
        case .pinTab, .pinTodayTab: if let tab { change { $0.setLocation(tab.id, .pinned) } }
        case .favoriteTab: if let tab { change { $0.setLocation(tab.id, .favorite) } }
        case .todayTab: if let tab { change { $0.setLocation(tab.id, .today) } }
        case .clearToday: clearToday()
        case .copyLink:
            if let tab {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(tab.url, forType: .string)
            }
        case .copyMarkdownLink:
            if let tab, let text = MarkdownLink.text(title: tab.title, url: tab.url) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            }
        case .pageQR:
            // Snapshot the tab's current URL, including query and fragment. Never substitute pinnedURL.
            if let tab {
                if pageQR?.url == tab.url {
                    pageQR = nil
                } else {
                    pageQR = PageQRRequest(url: tab.url, title: tab.title)
                }
            }
        case .tools: tools = BrowserTools()
        case .toggleSplitOrientation: change { $0.toggleSplitOrientation() }
        case .changeTabIcon:
            if let tab {
                iconPicker = SidebarIconRequest(id: .tab(tab.id), title: tab.title, current: tab.arcIcon)
            }
        case .renameTab: if let tab { rename(tab) }
        case .toggleKeepActive:
            guard let tab, change({ $0.toggleKeepActive(for: tab.id) }), let updated = self.tab(tab.id)
            else { return false }
            if updated.isKeptActive { preloadPages([updated]) }
            (controllers[tab.id] as? WebController)?.applyPageActivity(applicationActive: NSApp.isActive)
        case .toggleTabTag:
            guard let tab else { return false }
            return change { $0.toggleTag(for: tab.id) }
        case .resetPinned: if let tab { resetPinned(tab.id) }
        case .deleteTab: if let tab { removeSidebarTab(tab.id) }
        case .splitWithTab: if let tab { change { $0.split(with: tab.id) } }
        case .muteTab: if let tab { setMuted(!tab.isMuted, for: tab.id) }
        case .privateWindow: commandHost.openPrivateWindow()
        case .clearBrowsingData: confirmClearBrowsingData()
        case .capturePage: capturePage(save: false, annotate: false)
        case .savePageSnapshot: capturePage(save: true, annotate: false)
        case .annotateSnapshot: capturePage(save: false, annotate: true)
        case .tidyTitles:
            change { _ = $0.tidyUnpinnedTitles() }
        case .summarizePage: summarizeActivePage()
        case .translateSelection: translateActiveSelection()
        case .focusPlaying:
            if let id = playingTabIDs.first { select(id) }
        case .toggleMiniPlayer: miniPlayerVisible.toggle()
        case .refreshLiveFolders: refreshLiveFolders()
        case .newNote: createNote()
        case .showTray: trayVisible = true
        case .importBookmarks: importBookmarks()
        case .defaultBrowser: requestDefaultBrowser()
        case .adjustTabVolume:
            if let tab { volumeTabID = tab.id }
        case .askPage: askActivePage()
        case .captureRegion: capturePage(save: false, annotate: false, crop: true)
        case .newCanvas:
            let title = prompt(title: "新建画布", label: "画布名称", initial: "未命名画布") ?? ""
            createCanvas(title: title)
        }
        return true
    }
}
