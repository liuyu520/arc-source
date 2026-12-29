import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

/// Vault browser and editor. Passwords stay masked until a row is revealed.
struct PasswordsView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var vault: CredentialStore
    let filter: String
    @State private var editing: Credential?
    @State private var creating = false
    @State private var revealed: Set<UUID> = []

    init(store: BrowserStore, filter: String) {
        self.store = store
        self.vault = store.credentials
        self.filter = filter
    }

    private var rows: [Credential] {
        let scoped = vault.all.filter {
            $0.profileID == nil || $0.profileID == store.state.currentSpace.profileID
        }
        guard !filter.isEmpty else { return scoped }
        return scoped.filter {
            ($0.origin ?? $0.host).localizedCaseInsensitiveContains(filter)
                || $0.host.localizedCaseInsensitiveContains(filter)
                || $0.username.localizedCaseInsensitiveContains(filter)
                || $0.note.localizedCaseInsensitiveContains(filter)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if let error = vault.error {
                HStack {
                    Text(error).font(.caption).foregroundStyle(.red)
                    Button("重新读取") { vault.reload() }
                }.padding(.horizontal, 22)
            }
            if rows.isEmpty {
                Text(filter.isEmpty ? "还没有保存的密码。" : "没有匹配的登录项。")
                    .foregroundStyle(.secondary).padding(.top, 30)
                Spacer()
            } else {
                List {
                    ForEach(rows) { credential in
                        row(credential)
                    }
                }.listStyle(.inset)
            }
            Divider()
            HStack {
                Toggle(
                    "页面打开时自动填入唯一匹配的登录项",
                    isOn: Binding(
                        get: { vault.autofill }, set: { vault.setAutofill($0) }))
                Spacer()
                Button("新增登录…") { creating = true }.disabled(vault.error != nil)
            }.padding(14)
        }
        .sheet(isPresented: $creating) {
            CredentialEditor(vault: vault, profileID: store.state.currentSpace.profileID, credential: nil)
                .dialogMovable()
        }
        .sheet(item: $editing) { credential in
            CredentialEditor(
                vault: vault, profileID: store.state.currentSpace.profileID, credential: credential
            )
            .dialogMovable()
        }
    }

    private func row(_ credential: Credential) -> some View {
        HStack(spacing: 12) {
            Image(symbol: .key).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 3) {
                Text(credential.origin ?? credential.host + " · 仅手动填入").font(
                    .system(size: 13, weight: .medium)
                ).lineLimit(1)
                Text(credential.username.isEmpty ? "（无用户名）" : credential.username)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                if !credential.note.isEmpty {
                    Text(credential.note).font(.caption2).foregroundStyle(.tertiary).lineLimit(1)
                }
            }
            Spacer()
            Text(revealed.contains(credential.id) ? credential.password : "••••••••")
                .font(.system(size: 11, design: .monospaced)).textSelection(.enabled)
            Button {
                if revealed.contains(credential.id) {
                    revealed.remove(credential.id)
                } else {
                    revealed.insert(credential.id)
                }
            } label: {
                Image(symbol: .peek)
            }.buttonStyle(.plain).accessibilityLabel("显示密码")
            Button("编辑") { editing = credential }
            Button {
                vault.delete(credential.id)
            } label: {
                Image(symbol: .trash)
            }.buttonStyle(.plain).accessibilityLabel("删除")
        }.padding(.vertical, 6)
    }
}

private struct CredentialEditor: View {
    @ObservedObject var vault: CredentialStore
    let profileID: UUID
    let credential: Credential?
    @Environment(\.dismiss) private var dismiss
    @State private var host = ""
    @State private var username = ""
    @State private var password = ""
    @State private var note = ""
    @State private var length = 20
    @State private var preview = false
    @State private var scopeLegacy = false
    @State private var saveError: String?

    private static func address(for credential: Credential) -> String {
        if let origin = credential.origin { return origin }
        let host = credential.host
        // URL.host returns IPv6 addresses without brackets on current macOS.
        return host.contains(":") && !host.hasPrefix("[") ? "[\(host)]" : host
    }

    var body: some View {
        let site = CredentialSite(address: host)
        return Form {
            Section("站点") {
                TextField("example.com", text: $host).accessibilityLabel("站点地址")
                if site == nil && !host.isEmpty {
                    Text("请输入有效的 HTTP 或 HTTPS 站点地址。")
                        .font(.caption).foregroundStyle(.red)
                }
                TextField("用户名", text: $username)
                HStack {
                    if preview {
                        TextField("密码", text: $password)
                    } else {
                        SecureField("密码", text: $password)
                    }
                    Button {
                        preview.toggle()
                    } label: {
                        Image(symbol: .peek)
                    }.buttonStyle(.plain).accessibilityLabel("显示密码")
                }
                HStack {
                    Stepper("长度 \(length)", value: $length, in: 8...64)
                    Button("生成") { password = PasswordGenerator.make(length: length) }
                }
                TextField("备注", text: $note)
                if let credential, credential.origin == nil {
                    Toggle("将此登录项绑定到当前 Profile 和站点", isOn: $scopeLegacy)
                }
                if let saveError, vault.error == nil {
                    Text(saveError).font(.caption).foregroundStyle(.red)
                }
            }
            HStack {
                Button("取消") { dismiss() }
                Spacer()
                if let error = vault.error {
                    Text(error).font(.caption).foregroundStyle(.red)
                    Button("重新读取") { vault.reload() }
                }
                Button("保存") {
                    guard let site, !password.isEmpty else { return }
                    do {
                        try commit(site)
                        if length != vault.generatorLength { vault.generatorLength = length }
                        dismiss()
                    } catch {
                        saveError = error.localizedDescription
                    }
                }
                .disabled(site == nil || password.isEmpty || vault.error != nil)
                .keyboardShortcut(.defaultAction)
            }.padding(.top, 8)
        }
        .padding(18).frame(width: 420)
        .onAppear {
            length = vault.generatorLength
            guard let credential else { return }
            host = Self.address(for: credential)
            username = credential.username
            password = credential.password
            note = credential.note
        }
    }

    private func commit(_ site: CredentialSite) throws {
        if let credential {
            var existing = credential
            if existing.origin != nil || scopeLegacy
                || site.origin != CredentialSite(address: Self.address(for: existing))?.origin
            {
                existing.origin = site.origin
                existing.profileID = profileID
            }
            existing.host = Credential.normalize(site.host)
            existing.username = username
            existing.password = password
            existing.note = note
            try vault.save(existing, replacing: credential)
        } else {
            try vault.save(
                Credential(
                    host: site.host, username: username, password: password, note: note,
                    origin: site.origin, profileID: profileID))
        }
    }
}
