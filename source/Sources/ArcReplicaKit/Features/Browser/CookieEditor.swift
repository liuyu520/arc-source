import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI
import WebKit

struct CookieEditorTarget: Identifiable {
    let id = UUID()
    let page: WebController
    let address: String
}

extension WebController {
    /// Same eligibility rules as `websiteAutomationAddress`: a live, owned, non-private page with a URL.
    var cookieEditorAddress: String? {
        guard !transient, !privateSession, !isDisposed, store?.owns(self) == true else { return nil }
        guard let url = web.url, url.host?.isEmpty == false else { return nil }
        return url.absoluteString
    }

    var cookieHost: String? { URL(string: web.url?.absoluteString ?? "")?.host }
}

/// Default cookie keys offered as one-tap rows in every editor. The built-in key always stays;
/// extra keys the user promotes are kept in preferences so future editors reuse them.
enum CookieDefaults {
    static let storageKey = "cookieEditorDefaultKeys"
    static let builtIn = ["newpalmlightmeskey"]

    static func load() -> [String] {
        let saved = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
        return builtIn + saved.filter { !builtIn.contains($0) }
    }

    static func add(_ key: String) {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        var keys = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
        guard !keys.contains(key), !builtIn.contains(key) else { return }
        keys.append(key)
        UserDefaults.standard.set(keys, forKey: storageKey)
    }

    static func remove(_ key: String) {
        guard !builtIn.contains(key) else { return }
        var keys = UserDefaults.standard.stringArray(forKey: storageKey) ?? []
        keys.removeAll { $0 == key }
        UserDefaults.standard.set(keys, forKey: storageKey)
    }
}

/// Read and write this page's cookies in its WebKit data store.
struct CookieEditor: View {
    private struct Row: Identifiable {
        let id = UUID()
        var name: String
        var value: String
        var existing: HTTPCookie?
    }

    @ObservedObject var store: BrowserStore
    let target: CookieEditorTarget
    @State private var rows: [Row] = []
    @State private var removed: [HTTPCookie] = []
    @State private var loaded = false
    @State private var defaultKeys: [String] = CookieDefaults.load()
    @State private var newDefaultKey = ""
    @State private var feedback: String?

    private var host: String? { target.page.cookieHost }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("设置 Cookie").font(.title2.bold())
                Text(target.address).font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(target.address)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    if loaded {
                        ForEach($rows) { $row in
                            rowEditor($row)
                        }
                        if rows.isEmpty {
                            Text("此站点暂无 Cookie。").font(.callout).foregroundStyle(.secondary)
                        }
                    } else {
                        HStack { ProgressView().controlSize(.small); Text("正在读取 Cookie…").foregroundStyle(.secondary) }
                    }
                }
                .padding(3)
            }
            .frame(height: 220)
            HStack(spacing: 8) {
                Text("添加 Cookie").foregroundStyle(.secondary)
                Button {
                    rows.append(Row(name: "", value: ""))
                    feedback = nil
                } label: {
                    Label("新建", systemImage: "plus.circle")
                }
                Menu("默认键") {
                    ForEach(defaultKeys, id: \.self) { key in
                        Button(key) {
                            guard !rows.contains(where: { $0.name == key }) else { return }
                            rows.append(Row(name: key, value: ""))
                            feedback = nil
                        }
                    }
                    Divider()
                    if !defaultKeys.allSatisfy(CookieDefaults.builtIn.contains) {
                        Button("移除自定义默认键…") { showRemoveDefaults = true }
                    }
                }
                .fixedSize()
            }
            defaultKeyManager
            if let feedback {
                Text(feedback).foregroundStyle(.secondary).font(.callout)
            }
            Divider()
            HStack {
                Spacer()
                Button("取消") { store.cookieEditor = nil }.keyboardShortcut(.cancelAction)
                Button("保存") { save() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!loaded)
            }
        }
        .padding(20).frame(width: 552)
        .task { await load() }
        .onChange(of: current) { _, valid in
            if !valid, store.cookieEditor?.id == target.id { store.cookieEditor = nil }
        }
    }

    @State private var showRemoveDefaults = false

    private var current: Bool {
        store.cookieEditor?.id == target.id && store.activeWebController() === target.page
            && target.page.cookieEditorAddress == target.address
    }

    private func rowEditor(_ row: Binding<Row>) -> some View {
        HStack(spacing: 8) {
            TextField("名称", text: row.name)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Cookie 名称")
            TextField("值", text: row.value)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel("Cookie 值")
            if row.wrappedValue.existing != nil {
                Text("已有").font(.caption2).foregroundStyle(.secondary)
            }
            Button {
                if let existing = row.wrappedValue.existing { removed.append(existing) }
                rows.removeAll { $0.id == row.wrappedValue.id }
                feedback = nil
            } label: {
                Image(systemName: "minus.circle").frame(width: 18, height: 18)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("移除 Cookie")
            .help("移除")
        }
        .padding(10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: Radius.sm))
    }

    @ViewBuilder private var defaultKeyManager: some View {
        HStack(spacing: 8) {
            Text("默认键").foregroundStyle(.secondary)
            ForEach(defaultKeys, id: \.self) { key in
                HStack(spacing: 4) {
                    Text(key).font(.caption)
                    if !CookieDefaults.builtIn.contains(key) {
                        Button {
                            CookieDefaults.remove(key)
                            defaultKeys = CookieDefaults.load()
                        } label: {
                            Image(systemName: "xmark.circle").font(.caption)
                        }.buttonStyle(.borderless)
                    }
                }
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.quaternary.opacity(0.5), in: Capsule())
            }
            TextField("新默认键", text: $newDefaultKey)
                .textFieldStyle(.roundedBorder).frame(width: 160)
            Button("添加") {
                CookieDefaults.add(newDefaultKey)
                defaultKeys = CookieDefaults.load()
                newDefaultKey = ""
            }
            .disabled(newDefaultKey.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func load() async {
        guard let host else {
            loaded = true
            return
        }
        let cookies = await target.page.web.configuration.websiteDataStore.httpCookieStore.allCookies()
        guard current else { return }
        rows = cookies
            .filter { $0.domain == host || $0.domain == ".\(host)" }
            .sorted { $0.name < $1.name }
            .map { Row(name: $0.name, value: $0.value, existing: $0) }
        loaded = true
    }

    private func save() {
        guard loaded, let host, let url = URL(string: target.address) else { return }
        let jar = target.page.web.configuration.websiteDataStore.httpCookieStore
        let secure = (url.scheme?.lowercased() == "https")
        let expiration = Date().addingTimeInterval(365 * 24 * 3600)
        typealias CookieWrite = (WKHTTPCookieStore, @escaping () -> Void) -> Void
        let writes: [CookieWrite] =
            removed.map { cookie in
                { jar, done in jar.delete(cookie) { done() } }
            }
            + rows.filter { !$0.name.isEmpty }.map { row -> CookieWrite in
                var properties: [HTTPCookiePropertyKey: Any] = [
                    .domain: host, .path: "/", .name: row.name, .value: row.value, .expires: expiration,
                ]
                if secure { properties[.secure] = "TRUE" }
                guard let cookie = HTTPCookie(properties: properties) else {
                    feedback = "Cookie「\(row.name)」无法构造，请检查名称。"
                    return { _, _ in }
                }
                return { jar, done in jar.setCookie(cookie) { done() } }
            }
        var pending = writes.count
        guard pending > 0 else { store.cookieEditor = nil; return }
        func finish() {
            pending -= 1
            guard pending <= 0, current else { return }
            store.cookieEditor = nil
        }
        for write in writes { write(jar, finish) }
    }
}
