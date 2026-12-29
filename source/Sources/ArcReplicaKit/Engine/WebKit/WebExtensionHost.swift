import AppKit
import ArcReplicaCore
import Combine
import WebKit

@available(macOS 15.4, *)
@MainActor final class WebExtensionHost: ObservableObject {
    struct Item: Codable, Identifiable {
        let id: UUID
        let kind: LocalWebExtensionPackage.Kind
        let name: String
        let version: String
        var enabled = true
        /// Original Chrome extension ID for locally imported packages.
        var sourceID: String?
        /// User pinned this extension onto the address-bar toolbar. A disabled item keeps the flag
        /// so enabling it puts the button back. Missing keys in older catalogs mean "not pinned".
        var pinned = false
        /// Left-to-right order among pinned items. Newly pinned items go on the right, next to the menu.
        var toolbarOrder = 0

        init(id: UUID, kind: LocalWebExtensionPackage.Kind, name: String, version: String) {
            self.id = id
            self.kind = kind
            self.name = name
            self.version = version
        }

        private enum CodingKeys: String, CodingKey {
            case id, kind, name, version, enabled, sourceID, pinned, toolbarOrder
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(UUID.self, forKey: .id)
            kind = try container.decode(LocalWebExtensionPackage.Kind.self, forKey: .kind)
            name = try container.decode(String.self, forKey: .name)
            version = try container.decode(String.self, forKey: .version)
            enabled = try container.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
            sourceID = try container.decodeIfPresent(String.self, forKey: .sourceID)
            pinned = try container.decodeIfPresent(Bool.self, forKey: .pinned) ?? false
            toolbarOrder = try container.decodeIfPresent(Int.self, forKey: .toolbarOrder) ?? 0
        }
    }

    struct ScopeKey: Hashable {
        let profile: UUID
        let space: UUID?
    }

    private var catalog: [UUID: [Item]] = [:]
    @Published private(set) var isInstalling = false
    @Published private(set) var errors: [ScopeKey: [UUID: String]] = [:]
    private var catalogFailures: [UUID: String] = [:]
    private var scopes: [ScopeKey: WebExtensionScope] = [:]
    /// WebKit can request a redraw while SwiftUI is still flushing launch `.task`
    /// modifiers. Publishing on that turn aborts with "Attempt to use unknown class".
    private var appearanceRefreshPending = false
    private(set) var appearanceRevision = 0
    private let root: URL
    weak var store: BrowserStore?

    init(store: BrowserStore) {
        self.store = store
        root = store.repository.file.deletingLastPathComponent().appendingPathComponent(
            "Extensions", isDirectory: true)
    }

    func items(in profile: UUID) -> [Item] {
        prepareCatalog(profile)
        return catalog[profile] ?? []
    }

    /// Enabled pins, left to right. Disabled items keep their pin but do not take a toolbar slot.
    func pinnedItems(in profile: UUID) -> [Item] {
        let items = items(in: profile)
        return pinnedIndices(in: items).map { items[$0] }
    }

    private func pinnedIndices(in items: [Item]) -> [Int] {
        items.indices.filter { items[$0].enabled && items[$0].pinned }.sorted {
            (items[$0].toolbarOrder, $0) < (items[$1].toolbarOrder, $1)
        }
    }

    /// Pinned extensions first, in toolbar order, then the rest in catalog order.
    func extensionMenuItems(in profile: UUID) -> [Item] {
        let items = items(in: profile)
        return pinnedIndices(in: items).map { items[$0] } + items.filter { $0.enabled && !$0.pinned }
    }

    func failure(in profile: UUID) -> String? { catalogFailures[profile] }

    func icon(for id: UUID, in profile: UUID, size: NSSize) -> NSImage? {
        guard let store, store.state.currentSpace.profileID == profile else { return nil }
        let space = (store.activeController as? WebController)?.isolatedSpace
        return scopes[ScopeKey(profile: profile, space: space)]?.icon(for: id, size: size)
    }

    private func directory(_ profile: UUID) -> URL {
        root.appendingPathComponent(profile.uuidString, isDirectory: true)
    }

    private func itemDirectory(_ id: UUID, profile: UUID) -> URL {
        directory(profile).appendingPathComponent(id.uuidString, isDirectory: true)
    }

    private func catalogFile(_ profile: UUID) -> URL {
        directory(profile).appendingPathComponent("installed.json")
    }

    private func prepareCatalog(_ profile: UUID) {
        guard catalog[profile] == nil, catalogFailures[profile] == nil else { return }
        let file = catalogFile(profile)
        do {
            let items = try JSONDecoder().decode([Item].self, from: Data(contentsOf: file))
            guard Set(items.map(\.id)).count == items.count else { throw Failure.invalidCatalog }
            catalog[profile] = items
        } catch let error as NSError
            where error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoSuchFileError
        {
            catalog[profile] = []
        } catch {
            catalogFailures[profile] = "无法读取扩展清单，未覆盖原数据：\(error.localizedDescription)"
        }
    }

    func invalidateAppearance() {
        guard !appearanceRefreshPending else { return }
        appearanceRefreshPending = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.appearanceRefreshPending = false
            self.appearanceRevision += 1
            self.objectWillChange.send()
        }
    }

    private func save(_ items: [Item], profile: UUID) throws {
        prepareCatalog(profile)
        if let failure = catalogFailures[profile] { throw Failure.message(failure) }
        try FileManager.default.createDirectory(at: directory(profile), withIntermediateDirectories: true)
        try JSONEncoder().encode(items).write(to: catalogFile(profile), options: .atomic)
        appearanceRevision += 1
        objectWillChange.send()
        catalog[profile] = items
    }

    func scope(profile: UUID, space: UUID?, dataStore: WKWebsiteDataStore) -> WebExtensionScope {
        let key = ScopeKey(profile: profile, space: space)
        if let scope = scopes[key] { return scope }
        let scope = WebExtensionScope(host: self, key: key, dataStore: dataStore)
        scopes[key] = scope
        for item in items(in: profile) where item.enabled { start(item, in: scope) }
        return scope
    }

    func currentScope(in profile: UUID) -> WebExtensionScope? {
        guard let store, store.state.currentSpace.profileID == profile else { return nil }
        if let page = store.activeController as? WebController {
            return scope(
                profile: profile, space: page.isolatedSpace,
                dataStore: page.web.configuration.websiteDataStore)
        }
        return scope(profile: profile, space: nil, dataStore: store.dataStore(profile))
    }

    /// Toolbar reads must not create a scope just to paint a badge.
    func existingScope(in profile: UUID) -> WebExtensionScope? {
        guard let store, store.state.currentSpace.profileID == profile else { return nil }
        let space = (store.activeController as? WebController)?.isolatedSpace
        return scopes[ScopeKey(profile: profile, space: space)]
    }

    func performShortcut(_ event: NSEvent) -> Bool {
        guard let store else { return false }
        let responder = (event.window ?? NSApp.keyWindow)?.firstResponder
        if KeyboardFocus.nativeField(responder) { return false }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        guard flags.contains(.command) || flags.contains(.option) || flags.contains(.control) else {
            return false
        }
        return existingScope(in: store.state.currentSpace.profileID)?.performShortcut(event) ?? false
    }

    func install(from source: URL, profile: UUID, confirm: (PermissionSummary) -> Bool) async throws -> Item?
    {
        try await install(from: source, profile: profile, sourceID: nil, confirm: confirm)
    }

    /// Same install path, with the originating Chrome extension ID recorded for later re-runs.
    func install(
        from source: URL, profile: UUID, sourceID: String?,
        confirm: (PermissionSummary) -> Bool
    ) async throws -> Item? {
        guard !isInstalling, let store, store.state.profiles.contains(where: { $0.id == profile }) else {
            return nil
        }
        isInstalling = true
        defer { isInstalling = false }
        _ = items(in: profile)
        if let failure = catalogFailures[profile] { throw Failure.message(failure) }
        let id = UUID()
        let destination = itemDirectory(id, profile: profile)
        var keep = false
        defer { if !keep { try? FileManager.default.removeItem(at: destination) } }
        try FileManager.default.createDirectory(
            at: destination, withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        let kind = try await Task.detached(priority: .userInitiated) {
            try LocalWebExtensionPackage.copy(from: source, to: destination)
        }.value
        let package = try await readPackage(at: destination.appendingPathComponent(kind.rawValue))
        var item = Item(id: id, kind: kind, name: package.displayName!, version: package.displayVersion!)
        item.sourceID = sourceID
        guard confirm(PermissionSummary(package)), !store.isShuttingDown else { return nil }
        let initial =
            currentScope(in: profile)
            ?? scope(profile: profile, space: nil, dataStore: store.dataStore(profile))
        try initial.load(package, id: id)
        do { try save(items(in: profile) + [item], profile: profile) } catch {
            try initial.unload(id)
            throw error
        }
        keep = true
        for scope in scopes.values where scope.key.profile == profile && scope !== initial {
            start(item, in: scope)
        }
        return item
    }

    /// Bulk import reuses `install` without the permission sheet; an archived profile already
    /// granted the manifest permissions when the original Arc installed it. `enabled` mirrors the
    /// original switch state so a disabled extension does not come back running.
    func installArchived(from source: URL, sourceID: String, profile: UUID, enabled: Bool = true)
        async throws -> Item?
    {
        guard
            let item = try await install(
                from: source, profile: profile, sourceID: sourceID, confirm: { _ in true })
        else { return nil }
        // The item is already running after `install`; turning it off afterwards is the same
        // switch path the settings page uses, so scopes unload consistently.
        if !enabled { _ = try? setEnabled(false, id: item.id, profile: profile) }
        return item
    }

    func itemNames(profile: UUID) -> [Item] {
        items(in: profile)
    }

    @discardableResult
    func setEnabled(_ enabled: Bool, id: UUID, profile: UUID) throws -> Bool {
        var items = items(in: profile)
        guard let index = items.firstIndex(where: { $0.id == id }), items[index].enabled != enabled else {
            return false
        }
        let related = scopes.values.filter { $0.key.profile == profile }
        if !enabled {
            do {
                for scope in related { try scope.unload(id) }
            } catch {
                for scope in related { start(items[index], in: scope) }
                throw error
            }
        }
        let previous = items[index]
        items[index].enabled = enabled
        do { try save(items, profile: profile) } catch {
            if previous.enabled { for scope in related { start(previous, in: scope) } }
            throw error
        }
        if enabled { for scope in related { start(items[index], in: scope) } }
        return true
    }

    /// Pinning appends the button on the right. Unpinning leaves the extension in the menu only.
    func setPinned(_ pinned: Bool, id: UUID, profile: UUID) throws {
        var items = items(in: profile)
        guard let index = items.firstIndex(where: { $0.id == id }), items[index].pinned != pinned else {
            return
        }
        if pinned {
            let maxOrder = items.filter(\.pinned).map(\.toolbarOrder).max() ?? -1
            items[index].pinned = true
            items[index].toolbarOrder = maxOrder + 1
        } else {
            items[index].pinned = false
        }
        try save(items, profile: profile)
    }

    /// `towardPuzzle` moves the button right, toward the extensions menu. Only enabled pins move.
    func movePinned(_ id: UUID, profile: UUID, towardPuzzle: Bool) throws {
        var items = items(in: profile)
        let visible = pinnedIndices(in: items)
        guard let position = visible.firstIndex(where: { items[$0].id == id }) else { return }
        let destination = position + (towardPuzzle ? 1 : -1)
        guard visible.indices.contains(destination) else { return }
        for (order, index) in visible.enumerated() { items[index].toolbarOrder = order }
        let left = visible[position]
        let right = visible[destination]
        let leftOrder = items[left].toolbarOrder
        items[left].toolbarOrder = items[right].toolbarOrder
        items[right].toolbarOrder = leftOrder
        try save(items, profile: profile)
    }

    /// Rewrites the enabled pin order. IDs that are not currently enabled pins are ignored.
    func reorderPinned(_ ids: [UUID], profile: UUID) throws {
        var items = items(in: profile)
        let current = pinnedIndices(in: items)
        let byID = Dictionary(current.map { (items[$0].id, $0) }, uniquingKeysWith: { first, _ in first })
        let requested = ids.compactMap { byID[$0] }
        let requestedSet = Set(requested)
        let sequence = requested + current.filter { !requestedSet.contains($0) }
        guard sequence != current else { return }
        for (order, index) in sequence.enumerated() { items[index].toolbarOrder = order }
        try save(items, profile: profile)
    }

    func remove(_ item: Item, profile: UUID) throws {
        try setEnabled(false, id: item.id, profile: profile)
        try save(items(in: profile).filter { $0.id != item.id }, profile: profile)
        try FileManager.default.removeItem(at: itemDirectory(item.id, profile: profile))
    }

    func refreshTabs() {
        for scope in scopes.values where !scope.contexts.isEmpty { scope.scheduleTabRefresh() }
    }

    func dispose() {
        for scope in scopes.values {
            for id in Set(scope.contexts.keys).union(scope.pending.keys) { try? scope.unload(id) }
        }
        scopes.removeAll()
        store = nil
    }

    private func start(_ item: Item, in scope: WebExtensionScope) {
        guard scope.contexts[item.id] == nil, scope.pending[item.id] == nil else { return }
        let url = itemDirectory(item.id, profile: scope.key.profile).appendingPathComponent(
            item.kind.rawValue)
        scope.pending[item.id] = Task { [weak self, weak scope] in
            guard let self, let scope, !Task.isCancelled else { return }
            defer { if !Task.isCancelled { scope.pending[item.id] = nil } }
            let itemID = item.id
            let key = scope.key
            do {
                let package = try await readPackage(at: url)
                guard !Task.isCancelled else { return }
                try scope.load(package, id: itemID)
                // `@Published` writes notify immediately. A fast local package can resume
                // while the launch appearance flush is still running.
                DispatchQueue.main.async { [weak self] in
                    self?.errors[key]?[itemID] = nil
                }
            } catch {
                let message = error.localizedDescription
                guard !Task.isCancelled else { return }
                DispatchQueue.main.async { [weak self] in
                    self?.errors[key, default: [:]][itemID] = message
                }
            }
        }
    }

    private func readPackage(at url: URL) async throws -> WKWebExtension {
        let package = try await WKWebExtension(resourceBaseURL: url)
        guard package.manifestVersion == 2 || package.manifestVersion == 3,
            let name = package.displayName, !name.isEmpty,
            let version = package.displayVersion, !version.isEmpty
        else { throw Failure.invalidManifest }
        return package
    }

    enum Failure: LocalizedError {
        case invalidManifest, invalidCatalog
        case message(String)
        var errorDescription: String? {
            switch self {
            case .invalidManifest: "扩展需要有效的 Manifest V2 或 V3，以及名称和版本号。"
            case .invalidCatalog: "扩展清单包含重复的标识。"
            case .message(let text): text
            }
        }
    }

    struct PermissionSummary {
        let name: String
        let version: String
        let permissions: [String]
        let hosts: [String]
        let warnings: [String]

        @MainActor init(_ package: WKWebExtension) {
            name = package.displayName ?? "扩展"
            version = package.displayVersion ?? ""
            permissions = package.requestedPermissions.map(\.rawValue).sorted()
            hosts = package.allRequestedMatchPatterns.map(\.string).sorted()
            warnings = package.errors.map(\.localizedDescription)
        }
    }
}
