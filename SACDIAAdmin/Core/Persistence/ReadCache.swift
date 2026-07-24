import CryptoKit
import Foundation

/// File-backed cache for non-sensitive, user-scoped reads. Expired and corrupt entries are deleted
/// immediately; consumers treat an unavailable entry as a cache miss and must use the network.
actor ReadCache {
    private struct Entry: Codable, Sendable {
        let savedAt: Date
        let data: Data
    }

    private let root: URL
    private let now: @Sendable () -> Date

    init(directory: URL, now: @escaping @Sendable () -> Date = { Date() }) {
        root = directory
        self.now = now
    }

    func load(key: String, scope: CacheScope, policy: CachePolicy) throws -> Data? {
        guard case let .readOnly(ttl) = policy else {
            return nil
        }

        let url = fileURL(key: key, scope: scope)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return nil
        }

        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            try removeFileIfPresent(at: url)
            return nil
        }
        guard let entry = try? JSONDecoder().decode(Entry.self, from: data) else {
            try removeFileIfPresent(at: url)
            return nil
        }
        guard now().timeIntervalSince(entry.savedAt) <= ttl else {
            try removeFileIfPresent(at: url)
            return nil
        }

        return entry.data
    }

    func save(_ data: Data, key: String, scope: CacheScope, policy: CachePolicy) throws {
        guard case .readOnly = policy else {
            return
        }

        try FileManager.default.createDirectory(at: scopeDirectory(scope), withIntermediateDirectories: true)
        try JSONEncoder()
            .encode(Entry(savedAt: now(), data: data))
            .write(
                to: fileURL(key: key, scope: scope),
                options: [.atomic, .completeFileProtection]
            )
    }
    func purge(scope: CacheScope) throws {
        do {
            try FileManager.default.removeItem(at: scopeDirectory(scope))
        } catch let error as CocoaError {
            guard error.code == .fileNoSuchFile else { throw error }
        }
    }

    func purgeAll() throws {
        do {
            try FileManager.default.removeItem(at: root)
        } catch let error as CocoaError {
            guard error.code == .fileNoSuchFile else { throw error }
        }
    }

    func fileURL(key: String, scope: CacheScope) -> URL {
        scopeDirectory(scope).appendingPathComponent(digest(key))
    }

    private func scopeDirectory(_ scope: CacheScope) -> URL {
        root.appendingPathComponent(
            digest("\(scope.userID)\u{1F}\(scope.authorizationScope)"),
            isDirectory: true
        )
    }

    private func digest(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }

    private func removeFileIfPresent(at url: URL) throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch let error as CocoaError {
            guard error.code == .fileNoSuchFile else { throw error }
        }
    }
}

extension ReadCache: ProtectedReadCacheStore {}
