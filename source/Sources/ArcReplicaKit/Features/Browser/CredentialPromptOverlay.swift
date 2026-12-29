import ArcReplicaCore
import ArcReplicaDesign
import SwiftUI

/// Candidate list anchored under the toolbar when several logins match a page.
struct CredentialPickerOverlay: View {
    @ObservedObject var store: BrowserStore
    let request: CredentialPickerRequest
    @State private var revealed: UUID?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.clear.contentShape(Rectangle()).onTapGesture { store.dismissCredentialPicker(request) }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Image(symbol: .key).foregroundStyle(.secondary)
                    Text(request.host).font(.system(size: 12, weight: .medium)).lineLimit(1)
                    Spacer()
                    Button {
                        store.dismissCredentialPicker(request)
                    } label: {
                        Image(symbol: .close).font(.system(size: 10))
                    }.buttonStyle(.plain)
                }.padding(.horizontal, 14).padding(.vertical, 10)
                Divider()
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(request.credentials) { credential in
                            row(credential)
                            if credential.id != request.credentials.last?.id { Divider() }
                        }
                    }
                }
                .frame(idealHeight: min(CGFloat(request.credentials.count) * 56, 290), maxHeight: 290)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 330)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.lg))
            .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(.separator))
            .shadow(radius: 18, y: 6)
            .padding(.top, ReplicaTheme.pageTopFloatInset)
            .padding(.trailing, 12)
        }
    }

    private func row(_ credential: Credential) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(credential.username.isEmpty ? "（无用户名）" : credential.username)
                    .font(.system(size: 13, weight: .medium)).lineLimit(1)
                Text(revealed == credential.id ? credential.password : "••••••••")
                    .font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                revealed = revealed == credential.id ? nil : credential.id
            } label: {
                Image(symbol: .peek).font(.system(size: 11))
            }.buttonStyle(.plain).accessibilityLabel("显示密码")
            Button("填入") {
                store.fillCredential(credential, from: request)
            }
        }.padding(.horizontal, 14).padding(.vertical, 9)
    }
}

/// Save bar shown after a submit with a password that is not stored yet.
struct CredentialSaveBar: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var vault: CredentialStore
    let page: WebController
    let pending: PendingCredentialSave
    @State private var saveError: String?

    init(store: BrowserStore, page: WebController, pending: PendingCredentialSave) {
        self.store = store
        self.vault = store.credentials
        self.page = page
        self.pending = pending
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(symbol: .key).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                if let error = vault.error ?? saveError { Text(error).font(.caption).foregroundStyle(.red) }
                Text(pending.previous == nil ? "保存这个登录？" : "更新这个登录？")
                    .font(.system(size: 12, weight: .medium))
                Text(
                    pending.login.username.isEmpty
                        ? pending.login.site.origin
                        : "\(pending.login.username) · \(pending.login.site.origin)"
                )
                .font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Button("以后再说") { store.dismissCredentialSave(pending) }.buttonStyle(.plain)
                .foregroundStyle(.secondary)
            Button(vault.error == nil ? "保存" : "重试保存") {
                do { try store.acceptPendingCredentialSave(pending, from: page) } catch {
                    saveError = error.localizedDescription
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .frame(maxWidth: 400)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.lg))
        .overlay(RoundedRectangle(cornerRadius: Radius.lg).stroke(.separator))
        .shadow(radius: 18, y: 6)
        .onChange(of: pending.id) { saveError = nil }
    }
}
