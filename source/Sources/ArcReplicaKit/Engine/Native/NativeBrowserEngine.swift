import AppKit
import ArcNativeBridge
import ArcReplicaCore

/// Experimental adapter: currently exposed only by the disposable loopback UI check.
@MainActor final class NativeBrowserEngine: BrowserEngine {
    let displayName = "ArcCore（实验验证）"
    let profileRoot: URL
    let fixtureOrigin: URL
    private(set) var runtime: ARNativeRuntime?
    private var firstProfileID: UUID?
    private var directories: [UUID: String] = [:]
    private var loaded = Set<String>()
    private var waiting: [UUID: [(Result<String, Error>) -> Void]] = [:]
    private var requests: [BrowserProfile] = []
    private var loadingProfile = false
    private var stopping = false
    var terminationAccepted: Bool { runtime?.terminationAccepted == true }

    init(profileRoot: URL, fixtureOrigin: URL) {
        self.profileRoot = profileRoot
        self.fixtureOrigin = fixtureOrigin
    }

    /// Where the experimental native host looks for the original engine. A copy inside this
    /// bundle wins so the replica keeps working after `/Applications/Arc.app` is gone; the
    /// environment override and the installed Arc bundle remain as fallbacks.
    static func defaultFrameworkPath(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        bundle: Bundle = .main
    ) -> String? {
        let files = FileManager.default
        func usable(_ path: String) -> String? {
            files.isExecutableFile(atPath: path) ? path : nil
        }
        if let override = environment["ARC_CORE_FRAMEWORK"] { return usable(override) ?? override }
        if let resources = bundle.resourceURL?
            .appendingPathComponent("Frameworks/ArcCore.framework/ArcCore").path,
            let found = usable(resources)
        {
            return found
        }
        return usable("/Applications/Arc.app/Contents/Frameworks/ArcCore.framework/ArcCore")
    }

    func initialize(frameworkPath: String) throws {
        runtime = try ARNativeRuntime(
            frameworkPath: frameworkPath, profileRoot: profileRoot.path, mockKeychain: true)
        processNext()
    }

    func makeSession(id: UUID, profile: BrowserProfile, store: BrowserStore, transient: Bool)
        -> BrowserSession
    {
        if firstProfileID == nil { firstProfileID = store.state.profiles.first?.id }
        return NativeSession(id: id, profile: profile, store: store, transient: transient, engine: self)
    }

    func permits(_ url: URL) -> Bool {
        // `arc://` needs no network either; it is answered locally like in the WebKit engine.
        url.absoluteString == "about:blank" || ArcInternalScheme.isInternal(url)
            || (url.scheme == fixtureOrigin.scheme && url.host == fixtureOrigin.host
                && url.port == fixtureOrigin.port)
    }

    func directory(for profile: BrowserProfile) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            ensureDirectory(profile) { continuation.resume(with: $0) }
        }
    }

    func ensureDirectory(_ profile: BrowserProfile, completion: @escaping (Result<String, Error>) -> Void) {
        guard !stopping else {
            completion(.failure(StateError.invalid("原生内核正在退出。")))
            return
        }
        if firstProfileID == nil { firstProfileID = profile.id }
        if let directory = directories[profile.id], loaded.contains(directory) {
            completion(.success(directory))
            return
        }
        waiting[profile.id, default: []].append(completion)
        if !requests.contains(where: { $0.id == profile.id }) { requests.append(profile) }
        processNext()
    }

    private func finish(_ profile: BrowserProfile, result: Result<String, Error>) {
        if case .success(let directory) = result {
            directories[profile.id] = directory
            loaded.insert(directory)
        }
        let callbacks = waiting.removeValue(forKey: profile.id) ?? []
        requests.removeAll { $0.id == profile.id }
        loadingProfile = false
        callbacks.forEach { $0(result) }
        processNext()
    }

    private func processNext() {
        guard !stopping, !loadingProfile, let runtime, let profile = requests.first else { return }
        loadingProfile = true
        func load(_ directory: String) {
            runtime.loadDirectory(directory) { [weak self] ready in
                self?.finish(
                    profile,
                    result: ready ? .success(directory) : .failure(StateError.invalid("无法载入原生 Profile。")))
            }
        }
        if let directory = directories[profile.id] ?? profile.arcProfilePath
            ?? (profile.id == firstProfileID ? "Default" : nil)
        {
            load(directory)
            return
        }
        let before = Set(runtime.contextDirectories)
        do {
            try runtime.createContextNamed("ArcReplica-" + profile.id.uuidString) { [weak self] in
                let created = Set(runtime.contextDirectories).subtracting(before)
                guard created.count == 1, let directory = created.first else {
                    self?.finish(profile, result: .failure(StateError.invalid("无法确定新建原生 Profile 的目录。")))
                    return
                }
                load(directory)
            }
        } catch { finish(profile, result: .failure(error)) }
    }

    func hasCookie(_ name: String, profile: BrowserProfile) async throws -> Bool {
        let directory = try await directory(for: profile)
        return await withCheckedContinuation { continuation in
            runtime!.hasCookieNamed(name, inDirectory: directory) { continuation.resume(returning: $0) }
        }
    }

    func requestTermination(completion: @escaping (Bool) -> Void) {
        stopping = true
        var replied = false
        let answer: (Bool) -> Void = { [weak self] accepted in
            guard !replied else { return }
            replied = true
            if !accepted { self?.stopping = false }
            completion(accepted)
        }
        let result = runtime!.requestTermination(answer)
        fputs("NATIVE_HOST_ENGINE_REPLY \(result)\n", stderr)
        if result == NSApplication.TerminateReply.terminateNow.rawValue {
            answer(true)
        } else if result == NSApplication.TerminateReply.terminateCancel.rawValue {
            answer(false)
        }
    }
}
