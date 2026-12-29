import AppKit
import ArcReplicaCore
import Combine
import WebKit

/// Session-owned transfers keep running when their source tab closes.
@MainActor
final class DownloadCoordinator: NSObject, WKDownloadDelegate, WKNavigationDelegate, ObservableObject {
    private struct Transfer {
        let token = UUID()
        let download: WKDownload
        let profileID: UUID
        var observation: NSKeyValueObservation?
    }
    weak var store: BrowserStore?
    @Published private(set) var fractions: [UUID: Double] = [:]
    private var active: [UUID: Transfer] = [:]
    private var identifiers: [ObjectIdentifier: UUID] = [:]
    private var pausing = Set<UUID>()
    private var resumeViews: [UUID: WKWebView] = [:]
    var destinationProvider: ((UUID, String, @escaping (URL?) -> Void) -> Void)?

    init(store: BrowserStore) { self.store = store }
    var activeIDs: [UUID] { Array(active.keys) }
    private func record(_ id: UUID) -> DownloadRecord? { store?.state.downloadRecords?.first { $0.id == id } }
    private func change(_ id: UUID, _ mutation: (inout DownloadRecord) -> Void) {
        guard var record = record(id) else { return }
        mutation(&record)
        store?.recordDownload(record)
    }
    func adopt(
        _ download: WKDownload, profileID: UUID, resuming id: UUID? = nil, isolatedSpace: UUID? = nil,
        privateSession: Bool = false
    )
    {
        // A blob expires with its document; a data URL contains the file itself. Only a GET
        // address can be saved and requested again by the retry view.
        let request = download.originalRequest
        let source = request?.url.flatMap { url in
            request?.httpMethod == "GET" && ["http", "https"].contains(url.scheme?.lowercased())
                ? url.absoluteString : nil
        }
        var record = id.flatMap(record) ?? DownloadRecord(profileID: profileID, sourceURL: source)
        if id == nil { record.isolatedWebsiteSpaceID = isolatedSpace }
        identifiers[ObjectIdentifier(download)] = record.id
        active[record.id] = Transfer(download: download, profileID: profileID)
        download.delegate = self
        var running = record
        running.status = .running
        running.resumeData = nil
        running.error = nil
        running.finishedAt = nil
        // Later progress, cancellation and resume updates only mutate existing session records.
        if !privateSession { store?.recordDownload(running) }
        let key = record.id
        let token = active[key]!.token
        active[key]?.observation = download.progress.observe(\.fractionCompleted, options: [.new]) {
            [weak self] progress, _ in
            let fraction = progress.fractionCompleted
            Task { @MainActor in
                guard self?.active[key]?.token == token else { return }
                self?.fractions[key] = fraction
            }
        }
    }
    func download(
        _ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        guard let id = identifiers[ObjectIdentifier(download)], let transfer = active[id] else {
            completionHandler(nil)
            return
        }
        let filename = (suggestedFilename as NSString).lastPathComponent
        change(id) { $0.filename = filename }
        let resolved: (URL?) -> Void = { [weak self] url in
            self?.change(id) {
                $0.destination = url?.path
                if url == nil { $0.status = .cancelled }
            }
            completionHandler(url)
        }
        if let destinationProvider {
            destinationProvider(transfer.profileID, filename, resolved)
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = filename
        panel.directoryURL =
            store?.state.profiles.first(where: { $0.id == transfer.profileID })?.downloadDirectory
            .map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        panel.begin { result in resolved(result == .OK ? panel.url : nil) }
    }
    private func cleanup(_ id: UUID) {
        if let transfer = active.removeValue(forKey: id) {
            transfer.observation?.invalidate()
            identifiers.removeValue(forKey: ObjectIdentifier(transfer.download))
        }
        fractions.removeValue(forKey: id)
        pausing.remove(id)
        resumeViews.removeValue(forKey: id)
    }
    func downloadDidFinish(_ download: WKDownload) {
        guard let id = identifiers[ObjectIdentifier(download)] else { return }
        change(id) {
            $0.status = .completed
            $0.finishedAt = Date()
            $0.resumeData = nil
            $0.receivedBytes = max(0, download.progress.completedUnitCount)
            $0.expectedBytes = max(0, download.progress.totalUnitCount)
        }
        cleanup(id)
    }
    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        guard let id = identifiers[ObjectIdentifier(download)], !pausing.contains(id) else { return }
        change(id) {
            $0.status = .failed
            $0.error = error.localizedDescription
            $0.resumeData = resumeData
            $0.receivedBytes = max(0, download.progress.completedUnitCount)
        }
        cleanup(id)
    }
    func pause(_ id: UUID, completion: (() -> Void)? = nil) {
        guard let transfer = active[id], !pausing.contains(id) else {
            completion?()
            return
        }
        pausing.insert(id)
        change(id) { $0.status = .pausing }
        transfer.download.cancel { [weak self] data in
            self?.change(id) {
                $0.status = data == nil ? .interrupted : .paused
                $0.resumeData = data
                $0.receivedBytes = max(0, transfer.download.progress.completedUnitCount)
            }
            self?.cleanup(id)
            completion?()
        }
    }
    /// Retain resumable data before the final session snapshot, with a bounded native-loop deadline.
    func quiesce(completion: @escaping () -> Void) {
        let ids = activeIDs
        guard !ids.isEmpty else {
            completion()
            return
        }
        var remaining = Set(ids)
        var completed = false
        var timeout: Timer?
        func finish() {
            guard !completed else { return }
            completed = true
            timeout?.invalidate()
            completion()
        }
        timeout = Timer(timeInterval: 2, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                for id in remaining { self?.change(id) { $0.status = .interrupted } }
                finish()
            }
        }
        for mode in [RunLoop.Mode.common, .default, .modalPanel, .eventTracking] {
            RunLoop.main.add(timeout!, forMode: mode)
        }
        for id in ids {
            pause(id) {
                remaining.remove(id)
                if remaining.isEmpty { finish() }
            }
        }
    }

    private func dataStore(for record: DownloadRecord, in store: BrowserStore) -> WKWebsiteDataStore? {
        if let space = record.isolatedWebsiteSpaceID {
            return store.websiteDataStore(profileID: record.profileID, spaceID: space)
        }
        if let url = record.sourceURL.flatMap(URL.init(string:)), store.isolatesWebsite(url, profileID: record.profileID) {
            // Older records have no Space. Do not retry with the formerly shared cookies.
            store.message = "无法确定这项旧下载的来源 Space，请在目标 Space 重新发起下载。"
            return nil
        }
        return store.dataStore(record.profileID)
    }

    func resume(_ id: UUID) {
        guard let store, let record = record(id), active[id] == nil, let data = record.resumeData,
            store.state.profiles.contains(where: { $0.id == record.profileID })
        else { return }
        guard let dataStore = dataStore(for: record, in: store) else { return }
        let configuration = WebKitBrowserEngine.configuration(dataStore: dataStore)
        let view = WKWebView(frame: .zero, configuration: configuration)
        resumeViews[id] = view
        view.resumeDownload(fromResumeData: data) { [weak self] download in
            self?.adopt(download, profileID: record.profileID, resuming: id)
        }
    }
    func retry(_ id: UUID) {
        guard let store, let record = record(id), active[id] == nil,
            let url = record.sourceURL.flatMap(URL.init(string:)),
            ["http", "https"].contains(url.scheme?.lowercased() ?? "")
        else { return }
        guard let dataStore = dataStore(for: record, in: store) else { return }
        let configuration = WebKitBrowserEngine.configuration(dataStore: dataStore)
        let view = WKWebView(frame: .zero, configuration: configuration)
        resumeViews[id] = view
        view.navigationDelegate = self
        view.load(URLRequest(url: url))
    }
    func webView(
        _ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        // This hidden view was opened specifically to retry a download, including displayable files.
        decisionHandler(.download)
    }
    func webView(
        _ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload
    ) {
        guard let id = resumeViews.first(where: { $0.value === webView })?.key, let record = record(id) else {
            download.cancel { _ in }
            return
        }
        adopt(download, profileID: record.profileID, resuming: id)
    }
    func webView(
        _ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
    ) {
        guard let id = resumeViews.first(where: { $0.value === webView })?.key else { return }
        guard active[id] == nil, !WebKitBrowserEngine.isNavigationCancellation(error) else { return }
        change(id) {
            $0.status = .failed
            $0.error = error.localizedDescription
        }
        cleanup(id)
    }
}
