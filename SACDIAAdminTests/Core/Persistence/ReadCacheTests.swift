import CryptoKit
import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Protected read cache")
struct ReadCacheTests {
    @Test func derivesSHA256FileNamesWithoutPII() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let scope = CacheScope(userID: "member@example.com", authorizationScope: "club:42")
        let key = "evidence-review/pending?page=1"
        let cache = ReadCache(directory: root)

        try await cache.save(Data("value".utf8), key: key, scope: scope, policy: .readOnly(ttl: 60))
        let fileURL = await cache.fileURL(key: key, scope: scope)

        #expect(fileURL.lastPathComponent == sha256(key))
        #expect(fileURL.path.contains("member@example.com") == false)
        #expect(fileURL.path.contains("club:42") == false)
        #expect(fileURL.deletingLastPathComponent().lastPathComponent == sha256("member@example.com\u{1F}club:42"))
    }

    @Test func noStoreNeverWritesAndNeverReads() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "user-1", authorizationScope: "global")
        let url = await cache.fileURL(key: "sensitive", scope: scope)

        try await cache.save(Data("secret".utf8), key: "sensitive", scope: scope, policy: .noStore)
        try await cache.save(Data("persisted".utf8), key: "stored", scope: scope, policy: .readOnly(ttl: 60))

        #expect(FileManager.default.fileExists(atPath: url.path) == false)
        #expect(try await cache.load(key: "stored", scope: scope, policy: .noStore) == nil)
        #expect(try await cache.load(key: "sensitive", scope: scope, policy: .noStore) == nil)
    }

    @Test func expiresEntriesAtTheirTTL() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let clock = TestClock(date: Date(timeIntervalSinceReferenceDate: 0))
        let cache = ReadCache(directory: root, now: { clock.now })
        let scope = CacheScope(userID: "user-1", authorizationScope: "global")

        try await cache.save(Data("cached".utf8), key: "pending", scope: scope, policy: .readOnly(ttl: 60))
        #expect(try await cache.load(key: "pending", scope: scope, policy: .readOnly(ttl: 60)) == Data("cached".utf8))

        clock.advance(by: 61)
        #expect(try await cache.load(key: "pending", scope: scope, policy: .readOnly(ttl: 60)) == nil)
        let url = await cache.fileURL(key: "pending", scope: scope)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    @Test func removesCorruptEntriesAndPurgesKnownOrMissingScopes() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "user-1", authorizationScope: "global")
        let key = "pending"

        try await cache.save(Data("cached".utf8), key: key, scope: scope, policy: .readOnly(ttl: 60))
        let url = await cache.fileURL(key: key, scope: scope)
        try Data("not-json".utf8).write(to: url)

        #expect(try await cache.load(key: key, scope: scope, policy: .readOnly(ttl: 60)) == nil)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
        try await cache.purge(scope: scope)
        #expect(FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path) == false)
        try await cache.purge(scope: scope)
    }

    @Test func writesCompleteFileProtection() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "user-1", authorizationScope: "global")

        try await cache.save(Data("cached".utf8), key: "pending", scope: scope, policy: .readOnly(ttl: 60))
        let url = await cache.fileURL(key: "pending", scope: scope)

        #if targetEnvironment(simulator)
        #expect(FileManager.default.fileExists(atPath: url.path))
        #else
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        #expect(attributes[.protectionKey] as? FileProtectionType == .complete)
        #endif
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    private func sha256(_ value: String) -> String {
        SHA256.hash(data: Data(value.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}

private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Date

    init(date: Date) {
        value = date
    }

    var now: Date {
        lock.withLock { value }
    }

    func advance(by interval: TimeInterval) {
        lock.withLock { value.addTimeInterval(interval) }
    }
}
