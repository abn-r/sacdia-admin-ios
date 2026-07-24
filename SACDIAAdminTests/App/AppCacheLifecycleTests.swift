import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Protected cache session lifecycle")
@MainActor
struct AppCacheLifecycleTests {
    @Test func logoutPurgesScopeBeforeClearingTheSession() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let session = AppSession()
        let container = AppContainer(session: session, readCache: cache)
        let authorization = AuthorizationContext(permissions: [.countriesRead], globalRoles: ["admin"])
        await container.bootstrapAuthenticatedSession(userID: "member-1", authorization: authorization)
        let scope = try #require(session.cacheScope)
        try await cache.save(Data("cached".utf8), key: CountriesReadCacheKey.list, scope: scope, policy: .protectedCountriesRead)

        await container.signOut()
        #expect(session.isAuthorized == false)
        #expect(session.cacheScope == nil)
        #expect(try await cache.load(key: CountriesReadCacheKey.list, scope: scope, policy: .protectedCountriesRead) == nil)
    }

    @Test func accountOrAuthorizationScopeChangePurgesThePreviousScope() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let session = AppSession()
        let container = AppContainer(session: session, readCache: cache)
        let readOnly = AuthorizationContext(permissions: [.countriesRead], globalRoles: ["admin"])
        await container.bootstrapAuthenticatedSession(userID: "member-1", authorization: readOnly)
        let oldScope = try #require(session.cacheScope)
        try await cache.save(Data("old".utf8), key: CountriesReadCacheKey.list, scope: oldScope, policy: .protectedCountriesRead)

        await container.synchronizeAuthorization(userID: "member-2", authorization: .unavailable)
        #expect(try await cache.load(key: CountriesReadCacheKey.list, scope: oldScope, policy: .protectedCountriesRead) == nil)
        #expect(session.cacheScope == nil)
    }

    @Test func authorizationScopeChangePurgesThePreviousScopeForTheSameAccount() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let session = AppSession()
        let container = AppContainer(session: session, readCache: cache)
        let firstAuthorization = AuthorizationContext(permissions: [.countriesRead], globalRoles: ["admin"])
        await container.bootstrapAuthenticatedSession(userID: "member-1", authorization: firstAuthorization)
        let oldScope = try #require(session.cacheScope)
        try await cache.save(Data("old".utf8), key: CountriesReadCacheKey.list, scope: oldScope, policy: .protectedCountriesRead)

        let narrowedAuthorization = AuthorizationContext(permissions: [.countriesRead], globalRoles: ["coordinator"])
        await container.synchronizeAuthorization(userID: "member-1", authorization: narrowedAuthorization)

        #expect(session.cacheScope != oldScope)
        #expect(try await cache.load(key: CountriesReadCacheKey.list, scope: oldScope, policy: .protectedCountriesRead) == nil)
    }

    @Test func failedLocalCleanupSignsOutAndExposesARetryableNonSensitiveIssue() async {
        let cache = CleanupFailingCache()
        let credentialStore = CleanupFailingCredentialStore()
        let coordinator = SessionCoordinator(credentialStore: credentialStore)
        await coordinator.setAccessToken("access-token")
        let session = AppSession()
        let container = AppContainer(session: session, readCache: cache, sessionCoordinator: coordinator)
        await container.bootstrapAuthenticatedSession(
            userID: "member-1",
            authorization: AuthorizationContext(permissions: [.countriesRead], globalRoles: ["admin"])
        )

        await container.signOut()
        #expect(session.isAuthorized == false)
        #expect(await coordinator.currentAccessToken() == nil)
        #expect(container.sessionCleanupIssue?.components.contains(.protectedCache) == true)
        #expect(container.sessionCleanupIssue?.components.contains(.credentials) == true)

        await container.retrySessionCleanup()
        #expect(container.sessionCleanupIssue == nil)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }
}

private enum CleanupDoubleError: Error, Equatable, Sendable { case failure }

private actor CleanupFailingCache: ProtectedReadCacheStore {
    private var scopedFailuresRemaining = 1
    private var allFailuresRemaining = 1

    func load(key: String, scope: CacheScope, policy: CachePolicy) async throws -> Data? { nil }
    func save(_ data: Data, key: String, scope: CacheScope, policy: CachePolicy) async throws {}

    func purge(scope: CacheScope) async throws {
        guard scopedFailuresRemaining > 0 else { return }
        scopedFailuresRemaining -= 1
        throw CleanupDoubleError.failure
    }

    func purgeAll() async throws {
        guard allFailuresRemaining > 0 else { return }
        allFailuresRemaining -= 1
        throw CleanupDoubleError.failure
    }
}

private actor CleanupFailingCredentialStore: SessionCredentialStore {
    private var deleteFailuresRemaining = 1

    func load() async throws -> RefreshCredential? { nil }
    func save(_ credential: RefreshCredential) async throws {}

    func delete() async throws {
        guard deleteFailuresRemaining > 0 else { return }
        deleteFailuresRemaining -= 1
        throw CleanupDoubleError.failure
    }
}
