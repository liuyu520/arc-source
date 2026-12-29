import AppKit
import ArcReplicaCore
import Combine

/// One document in the current page's session history.
struct PageHistoryEntry: Equatable {
    enum Place: String, Equatable { case back, current, forward }
    var place: Place
    /// Distance from the current document. The current row is zero.
    var steps: Int
    var title: String
    var url: URL

    static func list(from rows: [[String: String]]) -> [PageHistoryEntry] {
        let raw: [(place: String, title: String, url: URL)] = rows.compactMap { row in
            guard let place = row["place"], let urlString = row["url"], !urlString.isEmpty,
                let url = URL(string: urlString)
            else { return nil }
            return (place, row["title"] ?? "", url)
        }
        let backCount = raw.filter { $0.place == "back" }.count
        var backSeen = 0
        var forwardSeen = 0
        var entries: [PageHistoryEntry] = []
        for row in raw {
            let place: Place
            let steps: Int
            switch row.place {
            case "back":
                backSeen += 1
                place = .back
                steps = backCount - backSeen + 1
            case "forward":
                forwardSeen += 1
                place = .forward
                steps = forwardSeen
            case "current":
                place = .current
                steps = 0
            default:
                continue
            }
            entries.append(
                PageHistoryEntry(place: place, steps: steps, title: label(title: row.title, url: row.url), url: row.url)
            )
        }
        return entries
    }

    static func label(title: String, url: URL) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let visible: String
        if trimmed.isEmpty {
            let host = url.displayHost ?? ""
            let path = url.path.isEmpty || url.path == "/" ? "" : url.path
            visible = host.isEmpty ? url.absoluteString : host + path
        } else {
            visible = trimmed
        }
        let limit = 80
        guard visible.count > limit else { return visible }
        return String(visible.prefix(limit - 1)) + "…"
    }
}

/// The UI talks to a page session; engine-specific views and navigation stay in adapters.
@MainActor class BrowserSession: NSObject, ObservableObject {
    let id: UUID
    let profileID: UUID
    weak var store: BrowserStore?
    let transient: Bool
    @Published var loading = false
    @Published var progress = 0.0
    @Published var canBack = false
    @Published var canForward = false
    @Published var failure: String? {
        didSet {
            if failure != nil, !transient { store?.preloadFailed(self) }
        }
    }
    /// Realtime audio indicator, independent of any persisted mute preference.
    /// Idle eviction keeps a page that is actually playing, capturing, or in picture in picture.
    var keepsRunningWhenIdle: Bool { audioPlaying }
    @Published var audioPlaying = false {
        didSet {
            guard audioPlaying != oldValue else { return }
            onAudioChanged?(audioPlaying)
        }
    }
    var onAudioChanged: ((Bool) -> Void)?
    /// Persisted mute preference. Adapters apply it to the page when they can.
    var muted = false {
        didSet {
            guard muted != oldValue else { return }
            applyMute()
        }
    }
    /// 1 is full volume. Applied to media elements; it does not replace the mute flag.
    var mediaVolume = 1.0 {
        didSet {
            guard mediaVolume != oldValue else { return }
            applyVolume()
        }
    }
    private(set) var isDisposed = false
    var onFinish: (() -> Void)?
    var onFailure: ((Error) -> Void)?
    var onDispose: (() -> Void)?

    init(id: UUID, profileID: UUID, store: BrowserStore?, transient: Bool) {
        self.id = id
        self.profileID = profileID
        self.store = store
        self.transient = transient
        super.init()
    }

    var renderView: NSView { preconditionFailure("A browser session requires a render adapter") }
    var url: URL? { nil }
    var title: String? { nil }
    var supportsFind: Bool { false }
    var findMemory = PageFind.Memory()
    var pageZoom: Double {
        get { 1 }
        set {}
    }
    func load(_ text: String) {
        guard let url = URL(string: text) else { return }
        load(URLRequest(url: url))
    }
    func load(_ request: URLRequest) { preconditionFailure("A browser session requires navigation") }
    func goBack() {}
    func goForward() {}
    /// Session history of this page, oldest first. The current document is included.
    func pageHistory() -> [PageHistoryEntry] { [] }
    /// Jump within the session history. `steps` is the distance from the current item.
    func go(toHistory place: PageHistoryEntry.Place, steps: Int) {}
    func reload(fromOrigin: Bool = false) {}
    func stopLoading() {}
    func printPage() {}
    func find(_ text: String, backward: Bool, completion: @escaping (Bool) -> Void) { completion(false) }
    func applyBoost() {}
    func restorePageFocus() {}
    func applyMute() {}
    func applyVolume() {}
    /// 「资源缓存」规则变化; 只有 WebKit 页面需要把新规则表送进页面。
    func staticResourceCacheRulesChanged(_ script: String) {}

    func updatePageInfo() {
        guard !isDisposed, !transient, let store, store.owns(self), let url, let tab = store.tab(id) else {
            return
        }
        let titleChanged =
            tab.customTitle == nil && (tab.arcID == nil || tab.location == .today)
            && title.map { !$0.isEmpty && $0 != tab.title } == true
        guard tab.url != url.absoluteString || titleChanged else { return }
        // Title and URL observations also arrive from parked pages. Only a visit updates recency.
        store.change { $0.navigate(id, to: url.absoluteString, title: title, now: tab.lastUsedAt, recordHistory: false) }
    }

    func dispose() {
        guard !isDisposed else { return }
        isDisposed = true
        onFinish = nil
        onFailure = nil
        renderView.removeFromSuperview()
        store = nil
        loading = false
        let completion = onDispose
        onDispose = nil
        completion?()
    }
}
