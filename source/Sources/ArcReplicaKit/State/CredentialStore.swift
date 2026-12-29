import ArcReplicaCore
import Combine
import Foundation

/// Owns the encrypted vault, the in-memory list and the per-page candidate query.
/// Passwords only leave this type on an explicit reveal or fill.
@MainActor final class CredentialStore: ObservableObject {
    enum EditError: LocalizedError {
        case invalid, duplicate, changed, missing
        case unavailable(String)

        var errorDescription: String? {
            switch self {
            case .invalid: return "请输入有效的站点和密码。"
            case .duplicate: return "此站点和 Profile 已有相同用户名的登录项，请编辑已有条目。"
            case .changed: return "此登录项已被更新。当前修改仍在表单中。"
            case .missing: return "此登录项已被删除。当前修改仍在表单中。"
            case .unavailable(let message): return message
            }
        }
    }

    @Published private(set) var all: [Credential] = []
    @Published private(set) var error: String?
    @Published var autofill = true

    private let vault: CredentialVault
    private static let autofillKey = "ArcReplica.credentialAutofill"
    private static let lengthKey = "ArcReplica.passwordLength"

    var generatorLength: Int {
        get { max(8, UserDefaults.standard.integer(forKey: Self.lengthKey).nonZero ?? 20) }
        set { UserDefaults.standard.set(max(8, newValue), forKey: Self.lengthKey) }
    }

    init(vault: CredentialVault) {
        self.vault = vault
        autofill = UserDefaults.standard.object(forKey: Self.autofillKey) as? Bool ?? true
        reload()
    }

    func reload() {
        do {
            let uses = all.reduce(into: [UUID: Date]()) { result, entry in
                if let date = entry.lastUsedAt { result[entry.id] = max(result[entry.id] ?? date, date) }
            }
            var rows = try vault.load()
            for index in rows.indices {
                if let date = uses[rows[index].id] { rows[index].recordUse(at: date) }
            }
            all = rows.sorted { $0.lastActivity > $1.lastActivity }
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    func candidates(for site: CredentialSite, profileID: UUID, manual: Bool) -> [Credential] {
        guard error == nil else { return [] }
        return all.filter { $0.available(at: site, in: profileID, manual: manual) }
    }

    func matchingAccounts(at site: CredentialSite, profileID: UUID, username: String) -> [Credential] {
        all.filter {
            $0.profileID == profileID && $0.username.utf8.elementsEqual(username.utf8)
                && $0.matches(site: site)
        }
    }

    /// Updates the exact entry whose contents the user saw when editing began.
    func save(_ entry: Credential, replacing original: Credential? = nil) throws {
        if let error { throw EditError.unavailable(error) }
        guard !Credential.normalize(entry.host).isEmpty, !entry.password.isEmpty else {
            throw EditError.invalid
        }
        let index: Int?
        if let original {
            guard let current = all.firstIndex(where: { $0.id == original.id }) else {
                throw EditError.missing
            }
            guard entry.id == original.id, all[current].hasSameEdit(as: original) else {
                throw EditError.changed
            }
            index = current
        } else {
            guard !all.contains(where: { $0.id == entry.id }) else { throw EditError.duplicate }
            index = nil
        }

        var updated = entry
        if let origin = entry.origin, let profile = entry.profileID {
            guard let site = CredentialSite(URL(string: origin)) else { throw EditError.invalid }
            let matches = matchingAccounts(at: site, profileID: profile, username: entry.username)
            // Older vaults can contain duplicate accounts. Allow edits by ID within the same account.
            guard matches.isEmpty || matches.contains(where: { $0.id == original?.id }) else {
                throw EditError.duplicate
            }
            updated.origin = site.origin
            updated.host = Credential.normalize(site.host)
        }

        updated.updatedAt = Date()
        var next = all
        if let index {
            if let used = next[index].lastUsedAt { updated.recordUse(at: used) }
            next[index] = updated
        } else {
            next.append(updated)
        }
        try commit(next)
    }

    func delete(_ id: UUID) { try? commit(all.filter { $0.id != id }) }

    /// Bulk import that keeps existing entries and skips exact host/username duplicates.
    func merge(_ entries: [Credential]) throws {
        if let error { throw EditError.unavailable(error) }
        let known = Set(all.map { $0.host + "\u{1}" + $0.username })
        var next = all
        for entry in entries {
            guard !known.contains(entry.host + "\u{1}" + entry.username) else { continue }
            next.append(entry)
        }
        guard next.count != all.count else { return }
        try commit(next)
    }

    func touch(_ id: UUID) {
        guard error == nil, let index = all.firstIndex(where: { $0.id == id }) else { return }
        let date = Date()
        var rows = all
        rows[index].recordUse(at: date)
        all = rows.sorted { $0.lastActivity > $1.lastActivity }
        vault.scheduleUse(id, at: date)
    }

    nonisolated func flushUses(completion: @escaping @Sendable () -> Void) {
        vault.flushUses(completion: completion)
    }

    func setAutofill(_ on: Bool) {
        autofill = on
        UserDefaults.standard.set(on, forKey: Self.autofillKey)
    }

    private func commit(_ rows: [Credential]) throws {
        if let error { throw EditError.unavailable(error) }
        do {
            all = try vault.save(rows).sorted { $0.lastActivity > $1.lastActivity }
            error = nil
        } catch {
            self.error = error.localizedDescription
            throw error
        }
    }
}

extension Int {
    fileprivate var nonZero: Int? { self == 0 ? nil : self }
}
