import Foundation

enum CachePolicy: Sendable, Equatable {
    case noStore
    case readOnly(ttl: TimeInterval)

    /// Countries are the only protected, user-scoped read cache in the current app.
    /// The short TTL limits stale administrative catalog data while still supporting brief outages.
    static let protectedCountriesRead = CachePolicy.readOnly(ttl: 5 * 60)
}

struct CacheScope: Hashable, Sendable {
    let userID: String
    let authorizationScope: String
}

/// Authentication bootstrap owns the real user identity and authorization scope.
/// Returning nil disables persistence rather than risking a cross-account cache read.
protocol CacheScopeProviding: Sendable {
    func protectedReadCacheScope() async -> CacheScope?
}

protocol ProtectedReadCacheStore: Sendable {
    func load(key: String, scope: CacheScope, policy: CachePolicy) async throws -> Data?
    func save(_ data: Data, key: String, scope: CacheScope, policy: CachePolicy) async throws
    func purge(scope: CacheScope) async throws
    func purgeAll() async throws
}
