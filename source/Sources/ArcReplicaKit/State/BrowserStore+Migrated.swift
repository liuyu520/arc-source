import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import UniformTypeIdentifiers
import WebKit

extension BrowserStore {
    func activeWebController() -> WebController? {
        if let page = cachedActiveController as? WebController { return page }
        if let tab = selectedTab, let page = controllers[tab.id] as? WebController { return page }
        return nil
    }

    func applyContentRules(for profiles: Set<UUID>) {
        let pages =
            controllers.values.compactMap { $0 as? WebController }
            + transientControllers.values.compactMap { $0.value as? WebController }
        for page in pages where profiles.contains(page.profileID) { contentRules.prepare(page) }
    }

    func clearBrowsingData(profileID: UUID, history: Bool, cookies: Bool, cache: Bool, since: Date) async {
        guard !isShuttingDown, !isDisposed else { return }
        if history { change { $0.clearHistory(profileID: profileID, since: since) } }
        var types = Set<String>()
        if cookies { types.insert(WKWebsiteDataTypeCookies) }
        if cache {
            types.formUnion([
                WKWebsiteDataTypeDiskCache, WKWebsiteDataTypeMemoryCache, WKWebsiteDataTypeFetchCache,
            ])
        }
        if !types.isEmpty {
            await clearWebsiteData(profileID: profileID, types: types, since: since)
        }
        message = "已清除当前 Profile 的所选浏览数据。"
    }

    func confirmClearBrowsingData() {
        let alert = NSAlert()
        alert.messageText = "清除当前 Profile 的浏览数据？"
        alert.informativeText = "将删除这个 Profile 的历史、Cookie 和缓存。其他 Profile 不受影响。"
        alert.addButton(withTitle: "清除")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let profile = state.currentSpace.profileID
        Task {
            await clearBrowsingData(
                profileID: profile, history: true, cookies: true, cache: true, since: .distantPast)
        }
    }

    func capturePage(save: Bool, annotate: Bool, crop: Bool = false) {
        guard let page = activeWebController() else { return }
        let title = selectedTab?.title ?? "截图"
        page.takeSnapshot { [weak self] image in
            Task { @MainActor in
                guard let self else { return }
                guard let image else {
                    self.message = "没有截到页面。"
                    return
                }
                if annotate || crop {
                    self.annotation = SnapshotAnnotation(image: image, cropping: crop)
                    return
                }
                if save {
                    let panel = NSSavePanel()
                    panel.allowedContentTypes = [.png]
                    panel.nameFieldStringValue = "snapshot.png"
                    guard panel.runModal() == .OK, let url = panel.url else { return }
                    self.writePNG(image, to: url)
                    return
                }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.writeObjects([image])
                self.message = "已复制「\(title)」的截图。"
            }
        }
    }

    func writePNG(_ image: NSImage, to url: URL) {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
            let png = rep.representation(using: .png, properties: [:])
        else {
            message = "无法编码截图。"
            return
        }
        do {
            try png.write(to: url)
            message = "已保存截图。"
        } catch {
            message = error.localizedDescription
        }
    }

    var trayDirectory: URL {
        repository.file.deletingLastPathComponent().appendingPathComponent("Tray")
    }

    func addTrayImage(_ image: NSImage, title: String) {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
            let png = rep.representation(using: .png, properties: [:])
        else { return }
        let filename = UUID().uuidString + ".png"
        do {
            try FileManager.default.createDirectory(at: trayDirectory, withIntermediateDirectories: true)
            try png.write(to: trayDirectory.appendingPathComponent(filename))
        } catch {
            message = error.localizedDescription
            return
        }
        var removed: [String] = []
        guard
            change({ state in
                var files = state.trayFiles ?? []
                files.insert(TrayFile(title: title, filename: filename), at: 0)
                if files.count > 12 {
                    removed = Array(files.dropFirst(12).map(\.filename))
                    files = Array(files.prefix(12))
                }
                state.trayFiles = files
            })
        else { return }
        for name in removed {
            try? FileManager.default.removeItem(at: trayDirectory.appendingPathComponent(name))
        }
        trayVisible = true
    }

    func removeTrayFile(_ id: UUID) {
        var filename: String?
        change { state in
            filename = state.trayFiles?.first { $0.id == id }?.filename
            state.trayFiles?.removeAll { $0.id == id }
        }
        if let filename {
            try? FileManager.default.removeItem(at: trayDirectory.appendingPathComponent(filename))
        }
    }

    func summarizeActivePage() {
        guard let page = activeWebController() else { return }
        page.web.evaluateJavaScript("document.body ? document.body.innerText.slice(0, 4000) : ''") {
            [weak self] value, _ in
            let text = (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            Task { @MainActor in
                self?.pageSummary = PageSummary(
                    title: "页面摘要", text: text.isEmpty ? "这一页没有可读文本。" : text)
            }
        }
    }

    func translateActiveSelection() {
        guard let page = activeWebController() else { return }
        page.web.evaluateJavaScript(
            "(window.getSelection().toString() || (document.body ? document.body.innerText.slice(0, 1500) : ''))"
        ) { [weak self] value, _ in
            let text = (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            Task { @MainActor in
                await self?.finishTranslation(text)
            }
        }
    }

    func finishTranslation(_ text: String) async {
        guard !text.isEmpty else {
            pageSummary = PageSummary(title: "翻译", text: "没有可翻译的文本。")
            return
        }
        guard #available(macOS 26.0, *) else {
            pageSummary = PageSummary(
                title: "翻译",
                text: "本机 SDK 里 TranslationSession 的公开构造从 macOS 26 起可用。当前系统已取出文本，但还不能调用系统翻译。\n\n\(text)"
            )
            return
        }
        do {
            let translated = try await SystemTranslation.translate(text)
            pageSummary = PageSummary(title: "翻译", text: translated)
        } catch {
            pageSummary = PageSummary(title: "翻译", text: error.localizedDescription)
        }
    }

    func refreshLiveFolders() {
        var total = 0
        change { state in
            for rule in state.liveFolderRules ?? [] {
                total += state.refreshLiveFolder(rule.id)
            }
        }
        message = total == 0 ? "实时文件夹没有新的历史可加入。" : "已从历史加入 \(total) 个标签。"
    }

    func createCanvas(title: String) {
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let profile = state.currentSpace.profileID
        change { state in
            var canvases = state.canvases ?? []
            canvases.insert(LocalCanvas(profileID: profile, title: name), at: 0)
            state.canvases = canvases
        }
        library = .canvas
    }

    func askActivePage() {
        guard let page = activeWebController() else { return }
        guard let question = prompt(title: "询问这一页", label: "问题", initial: "") else { return }
        page.web.evaluateJavaScript("document.body ? document.body.innerText.slice(0, 8000) : ''") {
            [weak self] value, _ in
            let text = (value as? String) ?? ""
            let answer = PageAnswer.answer(question: question, pageText: text)
            Task { @MainActor in
                self?.pageSummary = PageSummary(title: "页内问答", text: answer)
            }
        }
    }

    func createNote() {
        let profile = state.currentSpace.profileID
        change { state in
            var notes = state.notes ?? []
            notes.insert(LocalNote(profileID: profile, title: "未命名笔记"), at: 0)
            state.notes = notes
        }
        library = .notes
    }

    func importBookmarks() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.html, .json, .plainText]
        panel.allowsMultipleSelection = false
        panel.prompt = "导入"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        guard let data = try? Data(contentsOf: url) else {
            message = "无法读取所选文件。"
            return
        }
        let items = BookmarkFile.parse(data)
        guard !items.isEmpty else {
            message = "没有读到 http 或 https 书签。"
            return
        }
        var count = 0
        guard change({ count = $0.importBookmarks(items) }) else { return }
        message = "已导入 \(count) 条书签到当前 Space。"
    }

    func requestDefaultBrowser() {
        let alert = NSAlert()
        alert.messageText = "将 \(AppIdentity.current.displayName) 设为默认浏览器？"
        alert.informativeText = "系统会再确认一次。这只会修改本机打开 http 和 https 链接的应用。"
        alert.addButton(withTitle: "继续")
        alert.addButton(withTitle: "取消")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let app = Bundle.main.bundleURL
        NSWorkspace.shared.setDefaultApplication(at: app, toOpenURLsWithScheme: "https") {
            [weak self] error in
            Task { @MainActor in
                if let error {
                    self?.message = error.localizedDescription
                    return
                }
                NSWorkspace.shared.setDefaultApplication(at: app, toOpenURLsWithScheme: "http") { error in
                    Task { @MainActor in
                        self?.message = error?.localizedDescription ?? "已请求成为默认浏览器。"
                    }
                }
            }
        }
    }

    /// The content area is already drawing this tab. A sidebar thumbnail would only
    /// cover the page the user is reading: the selected tab, the other half of a
    /// two-pane split, or every pane of the open split group.
    func contentAlreadyShows(_ id: UUID) -> Bool {
        if let group = state.activeSplitGroup {
            return group.tabIDs.contains(id)
        }
        return selectedTab?.id == id || secondaryTab?.id == id
    }

    func scheduleSidebarPreview(_ id: UUID, hovering: Bool) {
        sidebarPreviewTask?.cancel()
        if !hovering {
            if sidebarPreviewTabID == id { sidebarPreviewTabID = nil }
            return
        }
        // The page is already on screen. Do not arm a thumbnail that the next
        // selection change could reveal.
        if contentAlreadyShows(id) {
            if sidebarPreviewTabID == id { sidebarPreviewTabID = nil }
            return
        }
        guard pointerCanRestToActivate() else { return }
        sidebarPreviewTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled, !contentAlreadyShows(id), pointerCanRestToActivate() else { return }
            sidebarPreviewTabID = id
        }
    }

    /// Shared by the space strip and the sidebar thumbnail. A dwell may change the
    /// window only while the pointer is up and nothing else is using it.
    /// A tagged tab selects itself after the pointer rests on it for a short dwell:
    /// the dwell is worth the same as the click on the row. Leaving the row, a drag,
    /// an open menu or a sheet cancels the dwell.
    func scheduleTaggedHoverSelect(_ id: UUID, hovering: Bool, tagged: Bool) {
        taggedHoverSelectTask?.cancel()
        taggedHoverSelectTask = nil
        guard hovering, tagged, state.taggedTabsSwitchOnHover,
            selectedTab?.id != id, pointerCanRestToActivate() else { return }
        taggedHoverSelectTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard !Task.isCancelled, pointerCanRestToActivate(), selectedTab?.id != id else { return }
            selectFromSidebar(id)
        }
    }

    func pointerCanRestToActivate() -> Bool {
        guard NSApp.isActive, NSEvent.pressedMouseButtons == 0, menuTrackingCount == 0,
            NSApp.modalWindow == nil, let window = NSApp.keyWindow, window.attachedSheet == nil
        else { return false }
        if palette != nil || library != nil || peek != nil || iconPicker != nil
            || credentialPicker != nil || websiteAutomation != nil || annotation != nil
            || pageQR != nil || tools != nil || volumeTabID != nil || pageSummary != nil
        {
            return false
        }
        return typeTravelQuery.isEmpty
    }

    /// Resting on a space icon switches to it. A pass across the row cancels the
    /// previous dwell, and the library button and the add button never arm one.
    func scheduleSpaceHoverSwitch(_ id: UUID, hovering: Bool) {
        if hovering {
            hoveredSpaceButtonID = id
            spaceHoverSwitchTask?.cancel()
            guard id != spaceHoverBlockedID else { return }
            guard pointerCanRestToActivate(), state.currentSpaceID != id else {
                // A drag or an open panel must not switch once the pointer is released
                // on the same icon. Leaving and entering again arms a new dwell.
                if !pointerCanRestToActivate() { spaceHoverBlockedID = id }
                return
            }
            spaceHoverSwitchTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled, hoveredSpaceButtonID == id, state.currentSpaceID != id else {
                    return
                }
                guard pointerCanRestToActivate() else {
                    spaceHoverBlockedID = id
                    return
                }
                spaceSwitchSkipsCentering = true
                switchSpace(id)
                if state.currentSpaceID != id { spaceSwitchSkipsCentering = false }
            }
        } else {
            // A neighbor may already have armed its own dwell. Only cancel the
            // one that still belongs to the icon being left, but always lift
            // that icon's block so coming back can arm again.
            if hoveredSpaceButtonID == id {
                hoveredSpaceButtonID = nil
                spaceHoverSwitchTask?.cancel()
            }
            if spaceHoverBlockedID == id { spaceHoverBlockedID = nil }
        }
    }

    func setSpaceStripPointerInside(_ inside: Bool) {
        spaceStripLeaveTask?.cancel()
        if inside {
            spaceStripPointerInside = true
            return
        }
        // A space switch redraws the sidebar and can report a one-frame exit.
        // Wait before treating the pointer as gone, so that flicker does not
        // slide the row or cancel a dwell that is still over an icon.
        spaceStripLeaveTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(50))
            guard !Task.isCancelled else { return }
            spaceStripPointerInside = false
            spaceHoverBlockedID = nil
        }
    }

    /// Hover and click already land on a visible icon. Centering would slide the
    /// row under a stationary pointer and switch whatever icon arrived next.
    func spaceStripShouldCenter() -> Bool {
        if spaceSwitchSkipsCentering {
            spaceSwitchSkipsCentering = false
            return false
        }
        guard spaceStripPointerInside else { return true }
        spaceHoverSwitchTask?.cancel()
        if let hoveredSpaceButtonID { spaceHoverBlockedID = hoveredSpaceButtonID }
        return false
    }

    func spaceStripShouldCenterOnResize() -> Bool {
        !spaceStripPointerInside
    }

    func setSpaceBackground(_ hex: String) {
        guard let color = SpaceThemeColor.normalizedHex(hex),
            let index = state.spaces.firstIndex(where: { $0.id == state.currentSpaceID }),
            let theme = SpaceThemeColor.applying(hex: color, to: state.spaces[index].arcTheme)
        else { return }
        // Undo puts this Space's color and theme back, wherever the user has switched by then.
        let spaceID = state.spaces[index].id
        let oldColor = state.spaces[index].color
        let oldTheme = state.spaces[index].arcTheme
        change {
            $0.spaces[index].color = color
            $0.spaces[index].arcTheme = theme
        }
        offerSettingsUndo("已修改 Space 配色") { state in
            if let i = state.spaces.firstIndex(where: { $0.id == spaceID }) {
                state.spaces[i].color = oldColor
                state.spaces[i].arcTheme = oldTheme
            }
        }
    }

    func setShortcut(command: BrowserCommandID, key: String, modifiers: NSEvent.ModifierFlags?) {
        let action = BrowserCommands.definition(command).nativeActionID ?? command.rawValue
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        // A shortcut lives in the key-binding document, which is also kept with the Arc import.
        let oldBindings = state.replicaKeyBindings
        let oldDocument = state.importedKeyBindingsDocument
        guard
            change({
                $0.setShortcutOverride(
                    action: action, key: trimmed.isEmpty ? "" : String(trimmed.prefix(1)),
                    modifierMask: trimmed.isEmpty ? nil : modifiers?.rawValue)
            })
        else { return }
        onCommandsChanged?()
        offerSettingsUndo("已修改快捷键") { state in
            state.restoreShortcutOverrides(bindings: oldBindings, importedDocument: oldDocument)
        }
    }
}
