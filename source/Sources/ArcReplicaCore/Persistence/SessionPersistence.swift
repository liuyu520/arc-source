import Foundation

/// Serializes immutable session snapshots without performing file I/O on the caller's thread.
/// Delayed updates coalesce; flush and snapshots share the same queue and repository safeguards.
// All mutable state and repository access are confined to queue.
public final class SessionPersistence: @unchecked Sendable {
    private struct Pending {
        let state: BrowserState
        let completion: (@Sendable (Result<Void, Error>) -> Void)?
    }

    private let queue = DispatchQueue(label: "ArcReplica.SessionPersistence", qos: .utility)
    private let repository: StateRepository
    private let delay: TimeInterval
    private var pending: Pending?
    private var scheduled: DispatchWorkItem?

    public init(file: URL, delay: TimeInterval = 0.4) {
        repository = StateRepository(file: file)
        self.delay = max(0, delay)
    }

    /// Completion reports the actual write attempt, on the persistence queue.
    /// Superseded, coalesced updates do not each trigger a write or a completion.
    public func schedule(_ state: BrowserState, completion: (@Sendable (Result<Void, Error>) -> Void)? = nil)
    {
        queue.async {
            self.pending = Pending(state: state, completion: completion)
            self.scheduled?.cancel()
            let work = DispatchWorkItem {
                self.scheduled = nil
                _ = self.writePending()
            }
            self.scheduled = work
            self.queue.asyncAfter(deadline: .now() + self.delay, execute: work)
        }
    }

    /// Completes only after this snapshot reaches disk, or throws the original repository error.
    public func flush(_ state: BrowserState) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            flush(state) { continuation.resume(with: $0) }
        }
    }

    /// Callback form is also usable from native event loops that do not service Swift tasks.
    public func flush(_ state: BrowserState, completion: @escaping @Sendable (Result<Void, Error>) -> Void) {
        queue.async {
            self.scheduled?.cancel()
            self.scheduled = nil
            self.pending = Pending(state: state, completion: self.pending?.completion)
            completion(self.writePending())
        }
    }

    public func snapshot(_ state: BrowserState, reason: String) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                continuation.resume(with: Result { try self.repository.saveSnapshot(state, reason: reason) })
            }
        }
    }

    private func writePending() -> Result<Void, Error> {
        guard let update = pending else { return .success(()) }
        pending = nil
        let result = Result { try repository.save(update.state) }
        // Retain failed data for an explicit retry; repository checks still run on every write.
        if case .failure = result { pending = update }
        update.completion?(result)
        return result
    }
}
