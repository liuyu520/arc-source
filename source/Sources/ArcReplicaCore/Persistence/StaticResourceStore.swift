import Foundation

/// 按地址保存静态资源响应的磁盘缓存。一个目录里是索引 `index.json` 和 `bodies/` 下的正文;
/// 所有 Profile 与 Space 共用, 隐私窗口也能命中。超出容量时淘汰最久未使用的条目。
public final class StaticResourceStore: @unchecked Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        public let url: String
        public let status: Int
        public let headers: [String: String]
        public let fetchedAt: Date
        public var lastUsedAt: Date
        public let byteCount: Int
    }

    public struct Record: Sendable {
        public let url: URL
        public let status: Int
        public let headers: [String: String]
        public let fetchedAt: Date
        public let data: Data
    }

    public static let defaultCapacityBytes = 1 << 30
    /// 单个资源的上限; 超过的(视频、超大包)不保存。
    public static let maximumBodyBytes = 64 << 20

    public let directory: URL
    public let capacityBytes: Int
    private let lock = NSLock()
    private var entries: [String: Entry]
    private let bodiesDirectory: URL
    private var indexDirty = false
    private let ioQueue = DispatchQueue(label: "com.arc.replica.static-resource-store", qos: .utility)

    public init(directory: URL, capacityBytes: Int = StaticResourceStore.defaultCapacityBytes) throws {
        self.directory = directory
        self.capacityBytes = max(capacityBytes, 1 << 20)
        bodiesDirectory = directory.appendingPathComponent("bodies", isDirectory: true)
        try FileManager.default.createDirectory(at: bodiesDirectory, withIntermediateDirectories: true)
        ioQueue.setSpecific(key: Self.ioKey, value: 1)
        let file = directory.appendingPathComponent("index.json")
        entries = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([String: Entry].self, from: $0) } ?? [:]
        // 上次退出时未写完索引留下的正文没有入口, 直接清理。
        let known = Set(entries.keys.map { $0 + ".body" })
        if let files = try? FileManager.default.contentsOfDirectory(atPath: bodiesDirectory.path) {
            for name in files where !known.contains(name) { try? FileManager.default.removeItem(at: bodiesDirectory.appendingPathComponent(name)) }
        }
    }

    public var count: Int { lock.lock(); defer { lock.unlock() }; return entries.count }
    public var byteCount: Int { lock.lock(); defer { lock.unlock() }; return entries.values.reduce(0) { $0 + $1.byteCount } }

    /// 返回未过期的条目; 过期的条目会被删除。
    public func record(for url: URL, maxAge: TimeInterval, now: Date = Date()) -> Record? {
        let key = StaticResourceCacheKey.fileName(for: url)
        lock.lock()
        guard let entry = entries[key] else { lock.unlock(); return nil }
        if now.timeIntervalSince(entry.fetchedAt) > maxAge {
            entries[key] = nil
            lock.unlock()
            removeBody(key)
            saveIndexSoon()
            return nil
        }
        entries[key]?.lastUsedAt = now
        lock.unlock()
        guard let data = try? Data(contentsOf: bodyURL(key)) else {
            lock.lock(); entries[key] = nil; indexDirty = true; lock.unlock()
            saveIndexSoon()
            return nil
        }
        return Record(
            url: url, status: entry.status, headers: entry.headers, fetchedAt: entry.fetchedAt, data: data)
    }

    /// 是否已有未过期的条目。
    public func hasFreshEntry(for url: URL, maxAge: TimeInterval, now: Date = Date()) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let entry = entries[StaticResourceCacheKey.fileName(for: url)] else { return false }
        return now.timeIntervalSince(entry.fetchedAt) <= maxAge
    }

    public func save(
        url: URL, status: Int, headers: [String: String], data: Data, now: Date = Date()
    ) throws {
        guard (200...299).contains(status), status != 204, status != 206, !data.isEmpty,
            data.count <= StaticResourceStore.maximumBodyBytes
        else { return }
        let key = StaticResourceCacheKey.fileName(for: url)
        try FileManager.default.createDirectory(at: bodiesDirectory, withIntermediateDirectories: true)
        // 排在 `record` 异步排队的过期删除之后, 否则删除可能落到这次刚写的正文上。
        var failure: (any Error)?
        onIO {
            do { try data.write(to: self.bodyURL(key), options: .atomic) }
            catch { failure = error }
        }
        if let failure { throw failure }
        lock.lock()
        let previous = entries[key]?.byteCount ?? 0
        entries[key] = Entry(
            url: url.absoluteString, status: status, headers: headers, fetchedAt: now, lastUsedAt: now,
            byteCount: data.count)
        indexDirty = true
        var evicted: [String] = []
        var total = entries.values.reduce(0) { $0 + $1.byteCount } - previous
        while total > capacityBytes, let oldest = entries.min(by: { $0.value.lastUsedAt < $1.value.lastUsedAt }) {
            entries[oldest.key] = nil
            total -= oldest.value.byteCount
            evicted.append(oldest.key)
        }
        lock.unlock()
        evicted.forEach(removeBody)
        saveIndexSoon()
    }

    public func removeAll() throws {
        lock.lock()
        let keys = [String](entries.keys)
        entries = [:]
        indexDirty = true
        lock.unlock()
        var failure: (any Error)?
        onIO {
            for key in keys {
                do { try FileManager.default.removeItem(at: self.bodyURL(key)) }
                catch let error as CocoaError where error.code == .fileNoSuchFile {}
                catch { failure = error }
            }
            self.writeIndexIfDirty()
        }
        if let failure { throw failure }
    }

    /// 立即写出索引; 退出前调用。会先等排在前面、尚未完成的写入。
    public func flush() { onIO { self.writeIndexIfDirty() } }

    private var indexFile: URL { directory.appendingPathComponent("index.json") }
    private func bodyURL(_ key: String) -> URL { bodiesDirectory.appendingPathComponent(key + ".body") }
    private static let ioKey = DispatchSpecificKey<UInt8>()

    /// 正文和索引都只在 `ioQueue` 上写, 删除才不会跑在写入前面。已经在队列上时直接执行。
    private func onIO(_ body: () -> Void) {
        if DispatchQueue.getSpecific(key: Self.ioKey) != nil { body() } else { ioQueue.sync(execute: body) }
    }

    private func removeBody(_ key: String) {
        ioQueue.async { [bodiesDirectory] in
            try? FileManager.default.removeItem(at: bodiesDirectory.appendingPathComponent(key + ".body"))
        }
    }

    /// 连续保存时合并成一次写入。
    private func saveIndexSoon() { ioQueue.async { [self] in writeIndexIfDirty() } }

    private func writeIndexIfDirty() {
        lock.lock()
        guard indexDirty else { lock.unlock(); return }
        indexDirty = false
        let snapshot = entries
        lock.unlock()
        let data = try? JSONEncoder().encode(snapshot)
        if let data { try? data.write(to: indexFile, options: .atomic) }
    }
}
