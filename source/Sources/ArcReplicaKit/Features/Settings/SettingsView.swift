import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import AuthenticationServices
import Combine
import Foundation
import Security
import SwiftUI

@MainActor final class BrowserPasskeyAccess: ObservableObject {
    typealias AuthorizationState = ASAuthorizationWebBrowserPublicKeyCredentialManager.AuthorizationState
    static let entitlement = "com.apple.developer.web-browser.public-key-credential" as CFString
    @Published private(set) var authorizationState: AuthorizationState?
    @Published private(set) var requesting = false
    private var manager: ASAuthorizationWebBrowserPublicKeyCredentialManager?

    private static let hasBrowserCapability: Bool = {
        var code: SecCode?
        var signer: SecRequirement?
        guard let task = SecTaskCreateFromSelf(nil),
            SecTaskCopyValueForEntitlement(task, entitlement, nil) as? Bool == true,
            SecCodeCopySelf([], &code) == errSecSuccess, let code,
            SecRequirementCreateWithString(
                "anchor apple generic and certificate leaf[subject.OU] exists" as CFString, [], &signer
            ) == errSecSuccess, let signer
        else { return false }
        return SecCodeCheckValidity(code, [], signer) == errSecSuccess
    }()

    var canRequest: Bool { authorizationState == .notDetermined && !requesting }

    var status: String {
        guard Self.hasBrowserCapability else {
            return "此版本缺少浏览器通行密钥权限。请安装使用 Apple 已批准的通行密钥描述文件签名的 Arc Replica。"
        }
        guard let authorizationState else { return "正在检查系统授权…" }
        switch authorizationState {
        case .authorized: return "已获系统授权。请在网站登录页选择使用通行密钥。"
        case .denied: return "访问已被拒绝。请在系统设置中搜索“通行密钥”，为 Arc Replica 开启浏览器访问。"
        case .notDetermined: return "点击“申请访问通行密钥”，然后在 macOS 提示中确认。"
        @unknown default: return "系统返回了未知授权状态。"
        }
    }

    func refresh() {
        guard !requesting, Self.hasBrowserCapability else { return }
        let manager = manager ?? ASAuthorizationWebBrowserPublicKeyCredentialManager()
        self.manager = manager
        authorizationState = manager.authorizationStateForPlatformCredentials
    }

    func requestAccess() {
        refresh()
        guard canRequest, let manager else { return }
        requesting = true
        manager.requestAuthorizationForPublicKeyCredentials { [weak self] state in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.authorizationState = state
                self.requesting = false
            }
        }
    }
}

/// 「已… · 撤销」: the last settings change, which can still be taken back. It goes away on its
/// own, and a later change takes its place.
struct SettingsUndoBar: View {
    @ObservedObject var store: BrowserStore

    var body: some View {
        HStack(spacing: 10) {
            Text(store.settingsUndo?.message ?? "")
            Spacer(minLength: 0)
            Button("撤销") { store.undoSettingsChange() }.accessibilityLabel("撤销设置修改")
            Button {
                store.dismissSettingsUndo()
            } label: {
                Image(symbol: .close)
            }
            .buttonStyle(.plain).accessibilityLabel("关闭撤销提示")
        }
        .font(.system(size: TypeScale.callout))
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.md, style: .continuous))
        .accessibilityIdentifier(InterfaceID.settingsUndo)
    }
}

private struct ResidentWebsiteInput: View {
    @ObservedObject var store: BrowserStore
    let label: String
    let example: String
    let fieldID: String
    let buttonID: String
    let add: (inout BrowserState, String) -> Bool
    @State private var input = ""
    @State private var feedback: String?
    @FocusState private var editing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                TextField(label, text: $input, prompt: Text(verbatim: example))
                    .labelsHidden().textFieldStyle(.roundedBorder)
                    .focused($editing)
                    .accessibilityLabel(label).accessibilityIdentifier(fieldID)
                    .onSubmit(submit)
                    .onChange(of: input) { _, value in
                        if !value.isEmpty { feedback = nil }
                    }
                Button("添加", action: submit)
                    .buttonStyle(.bordered)
                    .accessibilityLabel("添加" + label).accessibilityIdentifier(buttonID)
            }
            if let feedback {
                Text(verbatim: feedback).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func submit() {
        let address = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty else {
            feedback = "请输入" + label
            editing = true
            return
        }
        let count = store.state.residentWebsites?.count ?? 0
        var accepted = false
        guard store.change({ accepted = add(&$0, address) }) else {
            feedback = store.message ?? "暂时无法添加，请稍后再试。"
            return
        }
        guard accepted else {
            feedback = "请输入有效的 HTTP 或 HTTPS 地址，例如 " + example
            editing = true
            return
        }
        let sites = store.state.residentWebsites ?? []
        if sites.count > count, let site = sites.last {
            feedback = "已添加 " + site.fullAddress
            input = ""
        } else {
            feedback = "这条规则已存在"
        }
    }
}

struct SettingsView: View {
    private static let arcSyncTitle: LocalizedStringKey = "与原版 Arc 实时同步"
    private static let spaceColors = [
        (hex: "DBD4EF", title: "薰衣草"), (hex: "CADFD8", title: "薄荷"),
        (hex: "F0D2C2", title: "杏桃"), (hex: "CEDCEF", title: "雾蓝"),
    ]
    @ObservedObject var store: BrowserStore
    @ObservedObject var passkeyAccess: BrowserPasskeyAccess
    @State var css = ""
    @State var boostScript = ""
    @State var boostEnabled = true
    @State var routeHost = ""
    @State var routeLittle = false
    @State var newProfileName = ""
    @State private var passwordSettingsError: String?
    @State private var scrollTarget: SettingsCategory?
    @State private var scrollRequest = 0

    var body: some View {
        HStack(spacing: 0) {
            SettingsOutline(profileName: editedProfileName, choose: jump(to:))
            settingsForm
        }
    }

    /// The name the Profile-scoped chapters state in their heading.
    private var editedProfileName: String {
        let id = store.state.currentSpace.profileID
        return store.state.profiles.first { $0.id == id }?.name ?? "当前 Profile"
    }

    /// A jump is a request, not a selection: clicking the same chapter twice scrolls both times.
    private func jump(to category: SettingsCategory) {
        scrollTarget = category
        scrollRequest += 1
    }

    private var settingsForm: some View {
        ScrollViewReader { proxy in
            Form {
                settingsCategory(.general) {
                    FeatureGapSettings(store: store, group: .general)
                    localSessionSections
                }
                settingsCategory(.appearance) {
                    spaceColorSections
                    FeatureGapSettings(store: store, group: .theme)
                }
                settingsCategory(.profiles) {
                    spaceProfileSections
                    ProfileSettings(store: store)
                }
                settingsCategory(.tabs) {
                    residentSections
                    TabStyleSettings(store: store)
                    FeatureGapSettings(store: store, group: .tabs)
                }
                settingsCategory(.search) {
                    FeatureGapSettings(store: store, group: .search)
                }
                settingsCategory(.routing) {
                    LittleArcSettings(store: store)
                    linkRoutingSections
                }
                settingsCategory(.shortcuts) {
                    FeatureGapSettings(store: store, group: .shortcuts)
                }
                settingsCategory(.privacy) {
                    FeatureGapSettings(store: store, group: .privacy)
                }
                settingsCategory(.automation) { WebsiteAutomationSettings(store: store) }
                settingsCategory(.resourceCache) { StaticResourceCacheSettings(store: store) }
                settingsCategory(.passwords) {
                    passkeySections
                    passwordSections
                }
                settingsCategory(.boost) { boostSections }
                settingsCategory(.sync) {
                    arcConfigurationSettings
                    offlineDataSections
                    cloudSyncSections
                }
            }
            .formStyle(.grouped)
            .onAppear { loadBoost() }
            .accessibilityIdentifier(InterfaceID.settingsForm)
            .onChange(of: scrollRequest) { _, _ in
                guard let scrollTarget else { return }
                withMotion { proxy.scrollTo(scrollTarget, anchor: .top) }
            }
        }
        // What was just changed, and the way back, sits over the bottom of the form.
        .overlay(alignment: .bottom) {
            if store.settingsUndo != nil { SettingsUndoBar(store: store).padding(.bottom, 12) }
        }
    }

    /// A chapter opens with its own heading, so the form reads as eleven short chapters rather
    /// than one long scroll. The heading is a real row, and it carries the chapter's identity:
    /// it is what the outline scrolls to.
    @ViewBuilder private func settingsCategory<Content: View>(
        _ category: SettingsCategory, @ViewBuilder _ content: () -> Content
    ) -> some View {
        Section {
            SettingsCategoryHeading(
                category: category, profileName: editedProfileName,
                profileSpaces: store.state.spaces.filter {
                    $0.profileID == store.state.currentSpace.profileID
                }
                .map(\.title)
            )
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 14, leading: 4, bottom: 2, trailing: 4))
            .accessibilityIdentifier(InterfaceID.settingsHeading(category))
            .id(category)
        }
        content()
    }

    /// 通行密钥访问状态。只调整位置；授权逻辑在 `BrowserPasskeyAccess`。
    @ViewBuilder private var passkeySections: some View {
        Section("浏览器通行密钥访问") {
            Text(passkeyAccess.status)
            HStack {
                Button(passkeyAccess.requesting ? "正在等待系统授权…" : "申请访问通行密钥") {
                    passkeyAccess.requestAccess()
                }.disabled(!passkeyAccess.canRequest)
                Button("刷新状态") { passkeyAccess.refresh() }.disabled(passkeyAccess.requesting)
                if passkeyAccess.authorizationState == .denied,
                    let url = URL(string: "x-apple.systempreferences:")
                {
                    Button("打开系统设置") {
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        }
        .onAppear { passkeyAccess.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) {
            _ in
            passkeyAccess.refresh()
        }
    }

    /// 系统“密码”与自动填充入口。
    @ViewBuilder private var passwordSections: some View {
        Section("密码与自动填充") {
            if #available(macOS 15.0, *) {
                Text(
                    "点一下网页的用户名或密码框，在“\(BrowserCommands.passwordMenuTitle)”菜单中选择“\(store.commandHelp(.systemFillPassword))”，即可选取已保存的登录项。"
                )
                .font(.callout).foregroundStyle(.secondary)
            }
            HStack {
                if let passwords = NSWorkspace.shared.urlForApplication(
                    withBundleIdentifier: "com.apple.Passwords")
                {
                    Button("打开“密码”") {
                        passwordSettingsError = NSWorkspace.shared.open(passwords) ? nil : "无法打开系统“密码”应用。"
                    }
                }
                Button("自动填充设置…") {
                    Task {
                        do {
                            try await ASSettingsHelper.openCredentialProviderAppSettings()
                            passwordSettingsError = nil
                        } catch {
                            passwordSettingsError = error.localizedDescription
                        }
                    }
                }
            }
            if let passwordSettingsError {
                Text(passwordSettingsError).foregroundStyle(.secondary)
            }
        }
    }

    /// 从原 Arc 的离线归档补齐数据。只在继承了 Arc 配置时出现。
    @ViewBuilder private var offlineDataSections: some View {
        if let imported = store.state.arcImport {
            Section("离线数据") {
                if let archived = imported.offlineArchiveAt {
                    Text("支持数据已归档到本机私有目录：\(archived.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("尚未归档。归档后即使原 Arc 或 Arc 服务消失，历史、图标与登录数据仍可用。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                // A refused copy (original Arc still running) stays visible instead of being
                // swallowed by the transient banner, so the user knows what to fix.
                if imported.offlineCopyPending == true {
                    ForEach(imported.offlineGaps, id: \.self) {
                        Text($0).font(.caption).foregroundStyle(.orange)
                    }
                    Text("退出原 Arc 后再执行一次即可。").font(.caption).foregroundStyle(.secondary)
                }
                ForEach(imported.offlineNotes, id: \.self) {
                    Text($0).font(.caption).foregroundStyle(.secondary)
                }
                if imported.hasOfflineData {
                    let pairs: [(String, Int?)] = [
                        ("历史", imported.importedHistory), ("密码", imported.importedLogins),
                        ("Cookie", imported.importedCookies), ("图标", imported.importedIcons),
                        ("扩展", imported.importedExtensions), ("Boost", imported.importedBoosts),
                    ]
                    let counts: [String] = pairs.compactMap { pair in
                        guard let value = pair.1, value > 0 else { return nil }
                        return "\(pair.0) \(value)"
                    }
                    Text("已补齐：\(counts.joined(separator: "、"))")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("还没有任何一类离线数据补齐成功。").font(.caption).foregroundStyle(.secondary)
                }
                Toggle(
                    "复用原版 Arc 的浏览器 Cookie",
                    isOn: Binding(
                        get: { store.state.arcCookiesReused },
                        set: { on in store.change { $0.reusesArcCookies = on } })
                )
                .accessibilityIdentifier(InterfaceID.settingsReuseArcCookies)
                if store.state.arcCookiesReused {
                    Text("开启后，补齐与首次接管会读取原 Arc 的 Cookie，网站保持登录。关闭不会删除已经复用的 Cookie。")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("已关闭：补齐与首次接管都不再读取原 Arc 的 Cookie，网站需要重新登录；已经复用的 Cookie 会保留。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let stage = store.offlineImportStage {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(ArcOfflineImport.title(stage)).font(.caption)
                    }
                }
                Button(
                    store.state.arcCookiesReused
                        ? "从原 Arc 补齐历史、密码、Cookie、图标与扩展"
                        : "从原 Arc 补齐历史、密码、图标与扩展"
                ) {
                    Task { await store.runOfflineImport() }
                }
                .accessibilityIdentifier(InterfaceID.settingsOfflineImport)
                .disabled(store.offlineImportStage != nil)
                if store.state.arcCookiesReused {
                    Text(
                        "密码与 Cookie 使用钥匙串中的 Arc Safe Storage 解密，只写入复刻版的私有密码库和网站存储，不上传。先退出原 Arc 再补齐，才能刷新到最新 Cookie。"
                    ).font(.caption).foregroundStyle(.secondary)
                } else {
                    Text(
                        "密码使用钥匙串中的 Arc Safe Storage 解密，只写入复刻版的私有密码库，不上传。先退出原 Arc 再补齐，才能刷新到最新密码。"
                    ).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    /// 不会被挂起、也不会在离开后被关掉的网站。
    @ViewBuilder private var residentSections: some View {
        Section("一直保持打开") {
            Text(
                "写上网站地址后，这个网站不会被挂起，离开后也不会被关掉。协议和主机名要一致；端口、路径和末尾的点不算另一项。另一个协议、www 或其他主机不会跟着留下。"
            )
            .font(.caption).foregroundStyle(.secondary)
            ResidentWebsiteInput(
                store: store, label: "网站地址", example: "https://example.com",
                fieldID: "resident-website-address", buttonID: "resident-website-add"
            ) { $0.addResidentWebsite($1) }
            Text(
                "只想留住这个网站的一部分，就写网址前缀：以它开头的网址不会被挂起，离开后也不会被关掉，其余网址照常休息。只写到主机名为止，就是这个网站的全部。"
            )
            .font(.caption).foregroundStyle(.secondary)
            ResidentWebsiteInput(
                store: store, label: "网址前缀", example: "https://example.com/app/",
                fieldID: "resident-website-prefix", buttonID: "resident-website-prefix-add"
            ) { $0.addResidentWebsitePrefix($1) }
            ForEach(store.state.residentWebsites ?? []) { site in
                HStack {
                    Text(site.fullAddress).font(.system(.body, design: .monospaced))
                    if site.prefix != nil {
                        Text("只留以它开头的网址").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("删除") { store.change { $0.removeResidentWebsite(site.id) } }
                        .accessibilityIdentifier("resident-website-remove-\(site.id.uuidString)")
                }
            }
        }
    }

    /// 外部链接交给哪个 Space，或交给 Little Arc。
    @ViewBuilder private var linkRoutingSections: some View {
        Section("Air Traffic Control · 外部链接分流") {
            if let source = store.state.arcImport?.rawDocuments["StorableLinkRouting.json"] {
                ForEach(Array(source["rules"].array.enumerated()), id: \.offset) { _, rule in
                    let patterns = rule["sourceComponents"].array.compactMap {
                        $0["componentType"]["urlMatch"]["_1"].string
                    }
                    HStack {
                        Text(patterns.joined(separator: " · "))
                        Spacer()
                        Text("原 Arc 规则").foregroundStyle(.secondary)
                    }.font(.caption)
                }
            }
            HStack {
                TextField("域名后缀，例如 github.com", text: $routeHost)
                    .accessibilityIdentifier(InterfaceID.routingRuleHost)
                Toggle("这条规则在 Little Arc 打开", isOn: $routeLittle)
                Button(routeLittle ? "添加 Little Arc 规则" : "路由到当前 Space") {
                    let host = routeHost.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                    guard !host.isEmpty, !host.contains("/"), !host.contains(" ") else { return }
                    let before = store.state.routingRules
                    if store.change({
                        $0.routingRules.removeAll { $0.hostSuffix == host }
                        $0.routingRules.append(
                            RoutingRule(
                                hostSuffix: host, spaceID: $0.currentSpaceID,
                                opensInLittleArc: routeLittle ? true : nil))
                    }) {
                        store.offerSettingsUndo("已更新分流规则：\(host)") { $0.routingRules = before }
                    }
                    routeHost = ""
                    routeLittle = false
                }
            }
            ForEach(store.state.routingRules) { rule in
                HStack {
                    Text(rule.hostSuffix)
                    Image(symbol: .arrowRight)
                    Text(
                        rule.opensInLittleArc == true
                            ? "Little Arc"
                            : (store.state.spaces.first { $0.id == rule.spaceID }?.title ?? ""))
                    Spacer()
                    Button("删除") {
                        let before = store.state.routingRules
                        if store.change({ $0.routingRules.removeAll { $0.id == rule.id } }) {
                            store.offerSettingsUndo("已删除分流规则：\(rule.hostSuffix)") {
                                $0.routingRules = before
                            }
                        }
                    }
                }.font(.caption)
            }
        }
    }

    /// 当前网站的 Boost。
    @ViewBuilder private var boostSections: some View {
        Section("Boost · 当前网站样式") {
            if let host = store.selectedTab.flatMap({ URL(string: $0.url)?.host }) {
                Text(host).font(.system(.body, design: .monospaced))
                Text("为此域名编写 CSS，也可以另写一段页面脚本。保存后立即应用。").font(.caption).foregroundStyle(.secondary)
                TextEditor(text: $css).font(.system(size: 12, design: .monospaced)).frame(height: 120)
                    .border(.quaternary)
                Text("页面脚本").font(.caption).foregroundStyle(.secondary)
                TextEditor(text: $boostScript).font(.system(size: 12, design: .monospaced)).frame(height: 80)
                    .border(.quaternary)
                HStack {
                    Toggle("启用", isOn: $boostEnabled)
                    Spacer()
                    Button("保存 Boost") {
                        store.saveBoost(host: host, css: css, enabled: boostEnabled, javascript: boostScript)
                    }
                }
            } else {
                Text("先打开一个网站，再来编辑 Boost。").foregroundStyle(.secondary)
            }
        }
    }

    /// 文件夹云同步与冲突处理。
    @ViewBuilder private var cloudSyncSections: some View {
        Section("云同步") {
            Text(store.cloudStatus ?? "关闭时只保存在这台 Mac。开启后，Space、标签、路由和 Boost 会写入所选文件夹；密码库不会上传。")
                .font(.caption).foregroundStyle(.secondary)
            Toggle(
                "启用云同步",
                isOn: Binding(
                    get: { store.state.cloudSync?.enabled == true },
                    set: { store.setCloudSync(enabled: $0) }
                ))
            Button("选择同步文件夹…") {
                let panel = NSOpenPanel()
                panel.canChooseDirectories = true
                panel.canChooseFiles = false
                panel.canCreateDirectories = true
                panel.prompt = "用作同步文件夹"
                panel.message = "可以选择 iCloud 云盘里的文件夹。当前 ad-hoc 签名不能使用 iCloud 容器。"
                guard panel.runModal() == .OK, let url = panel.url else { return }
                store.useCloudDirectory(url)
            }
            if let conflict = store.cloudConflict {
                Text("云端修订 \(conflict.revision) 与本机冲突。")
                HStack {
                    Button("采用云端") { store.adoptCloudConflict() }
                    Button("保留本机并覆盖云端") { store.keepLocalCloudConflict() }
                }
            }
        }
    }

    /// 本地会话文件与引擎。
    @ViewBuilder private var localSessionSections: some View {
        Section("本地会话") {
            Text(store.repository.file.path).font(.caption).textSelection(.enabled)
            Text("\(AppIdentity.current.displayName) · \(store.engine.displayName) 引擎").font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    /// 当前 Space 使用的 Profile，以及新建 Profile。
    @ViewBuilder private var spaceProfileSections: some View {
        Section("Spaces 与 Profile") {
            Text(
                "同一 Profile 中的 Spaces 通常共享登录与 Favorites；指定站点的登录按 Space 隔离。不同 Profile 使用独立的 Cookie 和网站存储。"
            ).font(.caption)
                .foregroundStyle(.secondary)
            Picker(
                "当前 Space 的 Profile",
                selection: Binding(
                    get: { store.state.currentSpace.profileID },
                    set: { id in
                        store.change { state in
                            let sid = state.currentSpaceID
                            if let index = state.spaces.firstIndex(where: { $0.id == sid }) {
                                state.spaces[index].profileID = id
                            }
                            for i in state.tabs.indices where state.tabs[i].spaceID == sid {
                                state.tabs[i].profileID = id
                            }
                            state.repairSelections()
                        }
                    })
            ) { ForEach(store.state.profiles) { profile in Text(profile.name).tag(profile.id) } }
            HStack {
                TextField("新 Profile 名称", text: $newProfileName)
                Button("新建 Profile 与 Space") {
                    let name = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    store.change { state in
                        let id = state.addProfile(name: name)
                        state.addSpace(
                            title: name, profileID: id, color: "CEDCEF", icon: "person.crop.circle")
                    }
                    newProfileName = ""
                }.disabled(newProfileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    /// 当前 Space 的背景配色。
    @ViewBuilder private var spaceColorSections: some View {
        Section("Space 配色") {
            Picker(
                "Space 配色",
                selection: Binding(
                    get: { store.state.currentSpace.color.uppercased() },
                    set: store.setSpaceBackground)
            ) {
                ForEach(Self.spaceColors, id: \.hex) { color in Text(color.title).tag(color.hex) }
                let current = store.state.currentSpace.color.uppercased()
                if !Self.spaceColors.contains(where: { $0.hex == current }) {
                    Text("自定义（#\(current)）").tag(current)
                }
            }.accessibilityLabel("Space 配色")
        }
    }

    private var arcConfigurationSettings: some View {
        Section("原版 Arc") {
            Toggle(
                Self.arcSyncTitle,
                isOn: Binding(get: { store.state.isArcFollowEnabled }, set: store.setArcFollow)
            )
            .toggleStyle(.switch)
            .accessibilityLabel(Self.arcSyncTitle)
            .disabled(store.state.arcImport == nil && !store.state.isArcFollowEnabled)
            if let imported = store.state.arcImport {
                if store.state.isArcFollowEnabled {
                    Text(
                        "开启时立即检查，之后每 \(BrowserStore.arcFollowIntervalMinutes) 分钟检查并合并原版 Arc 对 Space、标签页和侧栏配置的更改。"
                    )
                    .font(.caption).foregroundStyle(.secondary)
                    HStack {
                        Button("立即检查") { store.pullArcConfiguration() }
                            .disabled(store.isReadingArcConfiguration)
                        if store.isReadingArcConfiguration {
                            Text("正在检查…").font(.caption).foregroundStyle(.secondary)
                        } else if store.arcFollowIssue == nil, let result = store.arcFollowCheckResult {
                            Text(result).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    if let issue = store.arcFollowIssue {
                        Text(issue).font(.caption).foregroundStyle(.orange)
                    }
                    if let conflicts = store.state.arcFollow?.conflicts, !conflicts.isEmpty {
                        Text("两边有 \(conflicts.count) 项配置冲突。处理前会备份当前会话。")
                            .font(.caption).foregroundStyle(.orange)
                        HStack {
                            Button("保留复刻版的冲突项") { Task { await store.resolveArcFollow(.keepReplica) } }
                            Button("采用原 Arc 的冲突项") { Task { await store.resolveArcFollow(.useArc) } }
                        }
                    }
                    if let date = store.state.arcFollow?.lastPulledAt {
                        Text("上次同步于 \(date.formatted(date: .abbreviated, time: .standard))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else {
                    Text("当前工作区独立保存。需要从原版 Arc 更新时，可以手动重新继承。")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Button("重新继承原 Arc 配置") { Task { await store.reimportArc() } }
                Text("重新继承前会备份当前复刻版会话。").font(.caption).foregroundStyle(.secondary)
                DisclosureGroup("已继承的配置") {
                    Text(
                        "\(store.state.spaces.count) 个 Spaces · \(store.state.tabs.count) 个标签 · \(store.state.folders.count) 个文件夹"
                    )
                    Text("包含原来的顺序、嵌套层级、分屏组、配色、归档和已支持设置。").font(.caption).foregroundStyle(.secondary)
                    Text(imported.sourceDirectory).font(.caption).textSelection(.enabled)
                    Text(imported.importedAt, style: .date).font(.caption)
                }
                ForEach(imported.warnings, id: \.self) {
                    Text($0).font(.caption).foregroundStyle(.secondary)
                }
            } else {
                Text("继承本机 Arc 的工作区配置后即可开启实时同步。").font(.caption).foregroundStyle(.secondary)
                if ArcSourceLocator.hasSidebar(ArcConfigurationImporter.defaultDirectory) {
                    Button("继承本机 Arc 的完整工作区配置") { Task { await store.reimportArc() } }
                }
            }
        }.disabled(store.isApplyingConfiguration)
    }

    func loadBoost() {
        if let host = store.selectedTab.flatMap({ URL(string: $0.url)?.host }),
            let boost = store.state.boosts.first(where: { $0.host == host })
        {
            css = boost.css
            boostScript = boost.javascript ?? ""
            boostEnabled = boost.enabled
        } else {
            boostScript = ""
        }
    }
}
