import AppKit
import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

struct ProfileSettings: View {
    @ObservedObject var store: BrowserStore
    @State private var selectedProfileID: UUID?
    private struct IntervalChoice {
        let profileID: UUID
        let hours: Double?
    }
    @State private var draft: IntervalChoice?
    @State private var showingArchiveInfo = false

    private static let intervals = TabArchiveInterval.allCases.filter { $0 != .twentySeconds }.map(\.hours)

    static func intervalLabel(_ hours: Double) -> String {
        if hours == 0 { return "永不" }
        if hours < 1 { return "\((hours * 3600).formatted()) 秒" }
        if hours > 24, hours.truncatingRemainder(dividingBy: 24) == 0 {
            return "\((hours / 24).formatted()) 天"
        }
        return "\(hours.formatted()) 小时"
    }

    var body: some View {
        let state = store.state
        let profile =
            state.profiles.first { $0.id == (selectedProfileID ?? state.currentSpace.profileID) }
            ?? state.defaultProfile
        let isDefault = profile.id == state.defaultProfile.id
        Section("Profile 设置") {
            Picker(
                "编辑 Profile",
                selection: Binding(
                    get: { profile.id },
                    set: {
                        selectedProfileID = $0
                        draft = nil
                    })
            ) {
                ForEach(state.profiles) { Text($0.name).tag($0.id) }
            }.accessibilityLabel("编辑 Profile")
            HStack {
                Text("标签页自动归档时间")
                Button {
                    showingArchiveInfo.toggle()
                } label: {
                    Image(symbol: .info)
                }
                .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("关于自动归档")
                .popover(isPresented: $showingArchiveInfo) {
                    Text(
                        "此 Profile 的所有 Space 共用这个设置。Today 标签从最后一次查看开始计时，正在显示的标签和分屏、固定标签与 Favorites 会保留。归档后可在资料库中恢复。"
                    )
                    .font(.callout).fixedSize(horizontal: false, vertical: true).padding(14).frame(width: 280)
                    .dialogMovable()
                }
                Spacer()
                Picker(
                    "标签页自动归档时间",
                    selection: Binding<Double?>(
                        get: {
                            if let draft, draft.profileID == profile.id { return draft.hours }
                            return isDefault
                                ? state.archiveAfterHours(for: profile.id) : profile.archiveHoursOverride
                        },
                        set: { hours in
                            let choice = IntervalChoice(profileID: profile.id, hours: hours)
                            if state.archiveIntervalCandidates(hours, profileID: profile.id).isEmpty {
                                apply(choice)
                            } else {
                                draft = choice
                            }
                        })
                ) {
                    if !isDefault {
                        Text(
                            "跟随默认 Profile（\(Self.intervalLabel(state.archiveAfterHours(for: state.defaultProfile.id)))）"
                        )
                        .tag(nil as Double?)
                    }
                    if let hours = profile.archiveHoursOverride, !Self.intervals.contains(hours) {
                        Text(Self.intervalLabel(hours)).tag(Optional(hours))
                    }
                    ForEach(Self.intervals, id: \.self) { hours in
                        Text(Self.intervalLabel(hours)).tag(Optional(hours))
                    }
                }.labelsHidden().help("Archive tabs after")
            }
            if let draft, draft.profileID == profile.id {
                let due = state.archiveIntervalCandidates(draft.hours, profileID: profile.id)
                let affected = Set(due.map(\.profileID))
                let names = state.profiles.filter { affected.contains($0.id) }.map(\.name).joined(
                    separator: "、")
                HStack {
                    Text(names.isEmpty ? "没有待归档标签。" : "\(names) 将归档 \(due.count) 个标签。")
                    Spacer()
                    Button("取消") { self.draft = nil }
                    Button("应用归档设置") { apply(draft) }
                }
            }
            if let undo = store.archiveUndos[profile.id] {
                HStack {
                    Text("已归档 \(undo.count) 个标签。")
                    Spacer()
                    Button("撤销归档设置") {
                        store.undoArchiveInterval(for: profile.id)
                    }
                }
            }
            SpaceCookieSites(store: store, profile: profile).id("isolation-" + profile.id.uuidString)
            CookieSites(store: store, profile: profile).id("renewal-" + profile.id.uuidString)
            Picker(
                "保留的近期网站",
                selection: Binding(
                    get: { profile.historyLimitOverride ?? 1000 },
                    set: { limit in
                        store.change { state in
                            if let i = state.profiles.firstIndex(where: { $0.id == profile.id }) {
                                state.profiles[i].historyLimitOverride = limit
                            }
                        }
                    })
            ) {
                Text("1000 条").tag(1000)
                Text("10000 条").tag(10000)
                Text("50000 条").tag(50000)
            }
        }
    }

    private struct SpaceCookieSites: View {
        @ObservedObject var store: BrowserStore
        let profile: BrowserProfile
        @State private var expanded = true
        @State private var input = ""
        @State private var subdomains = false
        @State private var editing: String?
        @FocusState private var focused: Bool

        private var sites: [SpaceCookieSite] { profile.effectiveSpaceCookieSites }
        private var current: SpaceCookieSite? {
            guard let tab = store.selectedTab, tab.profileID == profile.id else { return nil }
            return SpaceCookieSite(tab.url)
        }
        private var draft: SpaceCookieSite? { SpaceCookieSite(input, includesSubdomains: subdomains) }
        private var duplicate: Bool {
            sites.contains { $0.address == draft?.address && $0.address != editing }
        }

        var body: some View {
            DisclosureGroup("按 Space 隔离 Cookie", isExpanded: $expanded) {
                VStack(alignment: .leading, spacing: 9) {
                    Text("名单内的网站在每个 Space 中单独登录，其他网站在此 Profile 内共享登录。修改后，受影响的页面会重新加载，已有 Cookie 会保留。")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    ForEach(sites) { site in
                        HStack {
                            Text(verbatim: site.address).lineLimit(1).truncationMode(.middle)
                                .help(site.address)
                            if site.includesSubdomains {
                                Text("含子域").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 4)
                            Button("编辑") {
                                editing = site.address
                                input = site.address
                                subdomains = site.includesSubdomains
                                focused = true
                            }.accessibilityLabel("编辑隔离站点 " + site.address)
                            Button("移除") {
                                if save(sites.filter { $0.id != site.id }), editing == site.id { reset() }
                            }.accessibilityLabel("移除隔离站点 " + site.address)
                        }
                    }
                    HStack {
                        TextField("隔离站点", text: $input, prompt: Text("网站地址或服务器 IP"))
                            .labelsHidden().textFieldStyle(.roundedBorder).focused($focused)
                            .accessibilityLabel("隔离站点地址").onSubmit(submit)
                        Toggle("含子域", isOn: Binding(
                            get: { subdomains && draft?.supportsSubdomains != false },
                            set: { subdomains = $0 }
                        )).toggleStyle(.checkbox).fixedSize()
                            .disabled(draft?.supportsSubdomains == false)
                        if editing != nil { Button("取消", action: reset) }
                        Button(editing == nil ? "添加" : "保存", action: submit)
                            .disabled(draft == nil || duplicate)
                            .accessibilityLabel(editing == nil ? "添加隔离站点" : "保存隔离站点")
                    }
                    HStack {
                        if editing == nil, let current, !sites.contains(where: { $0.id == current.id }) {
                            Button("添加当前网站") { if save(sites + [current]) { reset() } }
                                .help(current.address)
                        }
                        Text(hint).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .buttonStyle(.bordered).padding(.vertical, 4)
            }
        }

        private var hint: String {
            if duplicate { return "该地址已在名单中，可以直接编辑。" }
            if input.isEmpty { return "默认使用 HTTPS。HTTP 服务器请加上 http://，端口和路径不影响匹配。" }
            guard let draft else { return "请输入有效的 HTTP 或 HTTPS 网站地址。" }
            return "将隔离 " + draft.address + (draft.includesSubdomains ? " 及其子域" : "")
        }

        private func submit() {
            guard let draft, !duplicate else { return }
            var next = sites
            if let editing {
                guard let i = next.firstIndex(where: { $0.id == editing }) else { reset(); return }
                next[i] = draft
            } else {
                next.append(draft)
            }
            if save(next) { reset() }
        }

        private func save(_ next: [SpaceCookieSite]) -> Bool {
            store.setSpaceCookieSites(next, for: profile.id)
        }

        private func reset() {
            editing = nil
            input = ""
            subdomains = false
        }
    }

    private struct CookieSites: View {
        @ObservedObject var store: BrowserStore
        let profile: BrowserProfile
        @State private var host = ""
        @State private var subdomains = false

        var body: some View {
            let sites = store.loginSites(profile.id)
            let draft = LoginCookieSite(host, includesSubdomains: subdomains)
            DisclosureGroup("登录 Cookie 续期站点") {
                ForEach(sites, id: \.host) { site in
                    HStack {
                        Text(site.host)
                        Toggle(
                            "含子域",
                            isOn: Binding(
                                get: { site.includesSubdomains },
                                set: { include in
                                    store.setLoginSites(
                                        sites.map { item in
                                            var next = item
                                            if next.host == site.host { next.includesSubdomains = include }
                                            return next
                                        }, for: profile.id)
                                }))
                        Button("停止续期") {
                            store.setLoginSites(sites.filter { $0.host != site.host }, for: profile.id)
                        }
                        Button("清除本站登录…") { confirmClear(site) }
                    }
                }
                HStack {
                    TextField("域名，例如 example.com", text: $host)
                    Toggle("含子域", isOn: $subdomains)
                    Button("添加") {
                        if let draft {
                            store.setLoginSites(sites + [draft], for: profile.id)
                            host = ""
                        }
                    }.disabled(draft == nil || sites.contains { $0.host == draft?.host })
                }
                Text("停止续期不会删除已有 Cookie。清除会移除该范围的所有 Cookie，可能同时清除站点偏好；不会撤销服务端会话。")
                    .font(.caption)
            }
        }

        /// Form inside the library sheet swallows SwiftUI alerts, so this uses the same
        /// NSAlert gate as other destructive buttons. `clearLoginSite` itself stays direct.
        private func confirmClear(_ site: LoginCookieSite) {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "清除「\(profile.name)」中 \(site.host) 的登录 Cookie？"
            let scope =
                site.includesSubdomains
                ? "将删除这个 Profile 里 \(site.host) 及其子域的 Cookie。"
                : "只删除这个 Profile 里域名正好是 \(site.host) 的 Cookie，子域不受影响。"
            alert.informativeText =
                scope + "本地登录会消失，用这些 Cookie 记住的站点偏好也会一起去掉。不会注销网站服务器上的会话，该站仍留在续期名单中。其他 Profile 不受影响。"
            alert.addButton(withTitle: "取消")
            alert.addButton(withTitle: "清除")
            guard alert.runModal() == .alertSecondButtonReturn else { return }
            let profileID = profile.id
            Task { await store.clearLoginSite(site, for: profileID) }
        }
    }

    private func apply(_ choice: IntervalChoice) {
        if store.applyArchiveInterval(choice.hours, profileID: choice.profileID) { draft = nil }
    }
}
