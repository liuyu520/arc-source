import AppKit
import ArcReplicaCore
import SwiftUI

struct FeatureGapSettings: View {
    @ObservedObject var store: BrowserStore
    @State var siteKeyword = ""
    @State var siteTitle = ""
    @State var siteTemplate = SearchTemplate.duckDuckGo
    @State var themeHex = ""
    @State var shortcutCommand = BrowserCommandID.reload
    @State var shortcutKey = ""
    @State var useCommand = true
    @State var useOption = false
    @State var useShift = false
    @State var useControl = false
    @State var liveHost = ""
    @State var liveFolder = UUID()
    @State var clearHistory = true
    @State var clearCookies = true
    @State var clearCache = false
    @State var choosingFolderIcon = false

    /// The sections this instance shows. Settings places one instance per chapter, so the
    /// chapters can be ordered without a section having to know its neighbours.
    let group: Group

    enum Group {
        case general
        case theme
        case tabs
        case search
        case shortcuts
        case privacy
    }

    init(store: BrowserStore, group: Group) {
        self.store = store
        self.group = group
    }

    @ViewBuilder var body: some View {
        switch group {
        case .general:
            imports
        case .theme:
            theme
        case .tabs:
            liveFolders
            tagsAndFolders
        case .search:
            searchEngines
        case .shortcuts:
            shortcuts
        case .privacy:
            contentBlocking
            browsingData
        }
    }

    private var contentBlocking: some View {
        Section("广告与追踪拦截") {
            Text("每个 Profile 单独编译一套内容规则。关闭后只从该 Profile 的页面移除，不影响其他 Profile。")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(store.state.profiles) { profile in
                Toggle(
                    profile.name,
                    isOn: Binding(
                        get: { profile.blocksAdsAndTrackers == true },
                        set: { enabled in
                            store.change { state in
                                guard let index = state.profiles.firstIndex(where: { $0.id == profile.id })
                                else { return }
                                state.profiles[index].blocksAdsAndTrackers = enabled
                            }
                        }))
            }
        }
    }

    private var browsingData: some View {
        Section("清除浏览数据") {
            Text("只作用于当前 Space 的 Profile。").font(.caption).foregroundStyle(.secondary)
            Toggle("历史", isOn: $clearHistory)
            Toggle("Cookie", isOn: $clearCookies)
            Toggle("缓存", isOn: $clearCache)
            Button("清除所选数据") { confirmClearSelected() }
                .disabled(!clearHistory && !clearCookies && !clearCache)
        }
    }

    /// The menu command always clears history, cookies and cache. This button clears only
    /// the checked rows, and names that selection so the prompt matches the deletion.
    private func confirmClearSelected() {
        let kinds = [
            clearHistory ? "历史" : nil, clearCookies ? "Cookie" : nil, clearCache ? "缓存" : nil,
        ].compactMap { $0 }
        guard !kinds.isEmpty else { return }
        let profileID = store.state.currentSpace.profileID
        let name = store.state.profiles.first { $0.id == profileID }?.name ?? "当前 Profile"
        let kept = [
            clearHistory ? nil : "历史", clearCookies ? nil : "Cookie", clearCache ? nil : "缓存",
        ].compactMap { $0 }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "清除「\(name)」的所选浏览数据？"
        alert.informativeText =
            "将删除这个 Profile 的\(kinds.joined(separator: "、"))。"
            + (kept.isEmpty ? "" : "\(kept.joined(separator: "、"))会保留。")
            + "其他 Profile 不受影响。"
        alert.addButton(withTitle: "取消")
        alert.addButton(withTitle: "清除")
        guard alert.runModal() == .alertSecondButtonReturn else { return }
        let history = clearHistory
        let cookies = clearCookies
        let cache = clearCache
        Task {
            await store.clearBrowsingData(
                profileID: profileID, history: history, cookies: cookies, cache: cache,
                since: .distantPast)
        }
    }

    private var searchEngines: some View {
        Section("搜索引擎与站点搜索") {
            Text("没有单独模板时仍使用 Google。站点搜索在命令栏输入关键词后按 Tab。")
                .font(.caption).foregroundStyle(.secondary)
            Picker(
                "当前 Profile 的默认搜索",
                selection: Binding(
                    get: {
                        store.state.profiles.first { $0.id == store.state.currentSpace.profileID }?
                            .searchURLTemplate ?? ""
                    },
                    set: { template in
                        store.change { state in
                            guard
                                let index = state.profiles.firstIndex(where: {
                                    $0.id == state.currentSpace.profileID
                                })
                            else { return }
                            state.profiles[index].searchURLTemplate = template.isEmpty ? nil : template
                        }
                    })
            ) {
                Text("Google（默认）").tag("")
                ForEach(SearchTemplate.presets, id: \.template) { preset in
                    Text(preset.title).tag(preset.template)
                }
            }
            TextField("关键词", text: $siteKeyword)
            TextField("名称", text: $siteTitle)
            TextField("模板，含 {searchTerms}", text: $siteTemplate)
            Button("添加站点搜索") {
                let site = SiteSearch(keyword: siteKeyword, title: siteTitle, urlTemplate: siteTemplate)
                guard site.isValid else {
                    store.message = "站点搜索需要短关键词，以及带 {searchTerms} 的 http 模板。"
                    return
                }
                store.change { state in
                    guard
                        let index = state.profiles.firstIndex(where: { $0.id == state.currentSpace.profileID }
                        )
                    else { return }
                    var sites = state.profiles[index].siteSearches ?? []
                    sites.removeAll { $0.keyword == site.keyword }
                    sites.append(site)
                    state.profiles[index].siteSearches = sites
                }
                siteKeyword = ""
                siteTitle = ""
            }
            ForEach(
                store.state.profiles.first { $0.id == store.state.currentSpace.profileID }?.siteSearches ?? []
            ) {
                site in
                HStack {
                    Text(site.keyword).font(.system(.body, design: .monospaced))
                    Text(site.title)
                    Spacer()
                    Button("删除") {
                        store.change { state in
                            guard
                                let index = state.profiles.firstIndex(where: {
                                    $0.id == state.currentSpace.profileID
                                })
                            else { return }
                            state.profiles[index].siteSearches?.removeAll { $0.id == site.id }
                        }
                    }
                }.font(.caption)
            }
        }
    }

    private var shortcuts: some View {
        Section("快捷键") {
            Text("保存后即可使用新快捷键。留空并保存会停用该命令的快捷键。")
                .font(.caption).foregroundStyle(.secondary)
            Picker("命令", selection: $shortcutCommand) {
                ForEach(BrowserCommands.definitions.filter { $0.section != nil }) { command in
                    Text(command.title).tag(command.id)
                }
            }
            .accessibilityLabel("命令")
            .onChange(of: shortcutCommand, initial: true) { _, command in
                let binding = BrowserCommands.definition(command).effectiveShortcut(in: store.state)
                shortcutKey = binding.key
                useCommand = binding.modifiers.contains(.command)
                useOption = binding.modifiers.contains(.option)
                useShift = binding.modifiers.contains(.shift)
                useControl = binding.modifiers.contains(.control)
            }
            TextField("按键", text: $shortcutKey).accessibilityLabel("按键")
            Toggle("⌘", isOn: $useCommand)
            Toggle("⌥", isOn: $useOption)
            Toggle("⇧", isOn: $useShift)
            Toggle("⌃", isOn: $useControl)
            Button("保存快捷键") {
                var flags = NSEvent.ModifierFlags()
                if useCommand { flags.insert(.command) }
                if useOption { flags.insert(.option) }
                if useShift { flags.insert(.shift) }
                if useControl { flags.insert(.control) }
                store.setShortcut(command: shortcutCommand, key: shortcutKey, modifiers: flags)
            }
        }
    }

    private var theme: some View {
        Section("空间主题") {
            TextField("背景色", text: $themeHex, prompt: Text("例如 DBD4EF")).accessibilityLabel("背景色")
            Button("应用背景色") { store.setSpaceBackground(themeHex) }
                .disabled(SpaceThemeColor.rgb(hex: themeHex) == nil)
        }
    }

    private var liveFolders: some View {
        Section("实时文件夹") {
            Text("按域名从当前 Profile 的历史补进文件夹，不删除已有标签，也不连接 Slack 或 Notion。")
                .font(.caption).foregroundStyle(.secondary)
            TextField("域名后缀", text: $liveHost)
            HStack {
                Picker("文件夹", selection: $liveFolder) {
                    ForEach(store.state.folders.filter { $0.spaceID == store.state.currentSpaceID }) {
                        folder in
                        Text(folder.title).tag(folder.id)
                    }
                }
                // The chapter says "对所有 Space 生效"; a rule is bound to one folder of this Space.
                SettingsScopeChip(scope: .space, hint: "规则绑定在这个文件夹上，跟着它所在的 Space。")
            }
            Button("添加并更新") {
                let host = liveHost.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                let folderID = liveFolder
                guard !host.isEmpty, !host.contains("/"),
                    store.state.folders.contains(where: { $0.id == folderID })
                else { return }
                store.change { state in
                    var rules = state.liveFolderRules ?? []
                    let rule = LiveFolderRule(folderID: folderID, hostSuffix: host)
                    rules.removeAll { $0.folderID == folderID && $0.hostSuffix == host }
                    rules.append(rule)
                    state.liveFolderRules = rules
                    _ = state.refreshLiveFolder(rule.id)
                }
                liveHost = ""
            }
        }
    }

    /// 「标记与文件夹」: what used to happen without a control for it.
    private var tagsAndFolders: some View {
        Section("标记与文件夹") {
            Text("打了标记的网站默认在打开应用时先载入，切过去就是热的。关掉后它们和其它固定标签一样，点到才载入。")
                .font(.caption).foregroundStyle(.secondary)
            Toggle(
                "标记的页面启动时自动载入",
                isOn: Binding(
                    get: { store.state.taggedPagesLoadOnLaunch },
                    set: { on in store.change { $0.loadsTaggedOnLaunch = on } })
            )
            .accessibilityIdentifier(InterfaceID.settingsTaggedLaunchLoad)
            Text("关掉后，鼠标停在打了标记的标签上只显示预览，和其它标签一样，点一下才切换。")
                .font(.caption).foregroundStyle(.secondary)
            Toggle(
                "打了标记的标签悬浮时自动切换",
                isOn: Binding(
                    get: { store.state.taggedTabsSwitchOnHover },
                    set: { on in store.change { $0.selectsTaggedOnHover = on } })
            )
            .accessibilityIdentifier(InterfaceID.settingsTaggedHoverSwitch)
            Text("下面两项只影响之后新建的文件夹，已有的文件夹不变。")
                .font(.caption).foregroundStyle(.secondary)
            Toggle(
                "新建的文件夹默认折叠",
                isOn: Binding(
                    get: { store.state.newFolderStartsCollapsed },
                    set: { on in store.change { $0.newFoldersStartCollapsed = on } })
            )
            .accessibilityIdentifier(InterfaceID.settingsNewFolderCollapsed)
            HStack {
                Button("新建文件夹的默认图标…") { choosingFolderIcon = true }
                if let icon = store.state.defaultFolderIcon {
                    NativeArcIcon(raw: icon, fallback: "folder").accessibilityLabel("当前默认图标")
                }
                Spacer(minLength: 0)
            }.sheet(isPresented: $choosingFolderIcon) {
                SidebarIconPicker(
                    store: store, title: "新建文件夹的默认图标", current: store.state.defaultFolderIcon,
                    defaultTarget: .folderDefault
                ) { icon in store.change { $0.setIcon(icon, for: .folderDefault) } }.dialogMovable()
            }
        }
    }

    private var imports: some View {
        Section("导入与默认浏览器") {
            Text("书签只从你选中的 HTML 或 Chrome JSON 读取，不打开钥匙串，也不申请全磁盘访问。")
                .font(.caption).foregroundStyle(.secondary)
            Button("导入书签…") { store.importBookmarks() }
            Button("设为默认浏览器…") { store.requestDefaultBrowser() }
        }
    }
}
