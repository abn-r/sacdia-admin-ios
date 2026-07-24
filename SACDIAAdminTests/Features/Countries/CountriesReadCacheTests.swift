import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Countries protected read cache")
struct CountriesReadCacheTests {
    @Test func documentsTheExplicitProtectedCountriesTTL() {
        guard case let .readOnly(ttl) = CachePolicy.protectedCountriesRead else {
            Issue.record("Countries must use the protected read policy")
            return
        }
        #expect(ttl == 5 * 60)
    }

    @Test func normalizesEndpointQueryCacheKeys() {
        #expect(CountriesReadCacheKey.list == "GET /admin/countries?")
        #expect(
            CountriesReadCacheKey.make(endpoint: "/admin/countries", query: ["z": "2", "a": "1"])
                == CountriesReadCacheKey.make(endpoint: "/admin/countries", query: ["a": "1", "z": "2"])
        )
    }

    @Test func isolatesCountriesByVerifiedUserAndAuthorizationScope() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let firstScope = CacheScope(userID: "member-1", authorizationScope: "permissions=countries:read;roles=admin")
        let secondScope = CacheScope(userID: "member-2", authorizationScope: "permissions=countries:read;roles=admin")
        let first = ScopeProvider(scope: firstScope)
        let second = ScopeProvider(scope: secondScope)

        let firstRepository = ProtectedCountriesRepository(repository: FixtureRepository(), cache: cache, scopeProvider: first)
        let secondRepository = ProtectedCountriesRepository(repository: FixtureRepository(), cache: cache, scopeProvider: second)

        _ = try await firstRepository.listCountries()
        #expect(await firstRepository.cachedCountries()?.map(\.id) == [1])
        #expect(await secondRepository.cachedCountries() == nil)
    }

    @Test func nilScopeFailsClosedWithoutReadOrWrite() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let repository = ProtectedCountriesRepository(repository: FixtureRepository(), cache: cache, scopeProvider: ScopeProvider(scope: nil))

        _ = try await repository.listCountries()
        #expect(await repository.cachedCountries() == nil)
        #expect(FileManager.default.fileExists(atPath: root.path) == false)
    }

    @Test @MainActor func staleWhileRevalidateShowsCachedThenReplacesItOnline() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scopeProvider = ScopeProvider(scope: CacheScope(userID: "member-1", authorizationScope: "countries-read"))
        let networkGate = CountriesNetworkGate()
        let repository = SuspendedCountriesRepository(
            countries: [Country(id: 2, name: "Nuevo", abbreviation: "NW", isActive: true)],
            networkGate: networkGate
        )
        let protected = ProtectedCountriesRepository(repository: repository, cache: cache, scopeProvider: scopeProvider)
        try await cache.save(
            try JSONEncoder().encode([Country(id: 1, name: "Anterior", abbreviation: "AN", isActive: true)]),
            key: CountriesReadCacheKey.list,
            scope: CacheScope(userID: "member-1", authorizationScope: "countries-read"),
            policy: .protectedCountriesRead
        )
        let store = CountriesListStore(repository: protected, authorization: AuthorizationContext(permissions: [.countriesRead]), networkAvailability: .online)

        let loadTask = Task { @MainActor in await store.load() }
        await networkGate.waitUntilRequestStarts()
        #expect(store.countries.map(\.id) == [1])
        #expect(store.isShowingCachedData)

        await networkGate.release()
        await loadTask.value
        #expect(store.countries.map(\.id) == [2])
        #expect(store.isShowingCachedData == false)
        #expect(await protected.cachedCountries()?.map(\.id) == [2])
        #expect(await repository.listCalls == 1)
    }

    @Test @MainActor func offlineKeepsCachedCountriesReadOnlyWithoutCallingNetwork() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "member-1", authorizationScope: "countries-read")
        let repository = FixtureRepository()
        let protected = ProtectedCountriesRepository(repository: repository, cache: cache, scopeProvider: ScopeProvider(scope: scope))
        try await cache.save(try JSONEncoder().encode([Country(id: 1, name: "México", abbreviation: "MX", isActive: true)]), key: CountriesReadCacheKey.list, scope: scope, policy: .protectedCountriesRead)
        let store = CountriesListStore(repository: protected, authorization: AuthorizationContext(permissions: [.countriesRead]), networkAvailability: .offline)

        await store.load()
        #expect(store.countries.map(\.id) == [1])
        #expect(store.isShowingCachedData)
        #expect(store.canCreate == false)
        #expect(await repository.listCalls == 0)
    }

    @Test func successfulMutationInvalidatesButFailurePreservesTheCachedList() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "member-1", authorizationScope: "countries-read")
        let scopeProvider = ScopeProvider(scope: scope)
        let successful = ProtectedCountriesRepository(repository: FixtureRepository(), cache: cache, scopeProvider: scopeProvider)
        _ = try await successful.listCountries()
        _ = try await successful.deactivateCountry(id: 1)
        #expect(await successful.cachedCountries() == nil)

        let failing = ProtectedCountriesRepository(repository: FixtureRepository(failsDeactivate: true), cache: cache, scopeProvider: scopeProvider)
        _ = try await successful.listCountries()
        await #expect(throws: FixtureError.failure) { _ = try await failing.deactivateCountry(id: 1) }
        #expect(await failing.cachedCountries()?.map(\.id) == [1])
    }

    @Test func conflictMutationPreservesTheCachedList() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "member-1", authorizationScope: "countries-read")
        let provider = ScopeProvider(scope: scope)
        let cached = ProtectedCountriesRepository(repository: FixtureRepository(), cache: cache, scopeProvider: provider)
        _ = try await cached.listCountries()
        let conflict = ProtectedCountriesRepository(repository: FixtureRepository(deactivateConflict: true), cache: cache, scopeProvider: provider)

        await #expect(throws: APIError.self) { _ = try await conflict.deactivateCountry(id: 1) }
        #expect(await conflict.cachedCountries()?.map(\.id) == [1])
    }

    @Test func failedPurgeStillBlocksStaleCountriesAfterConfirmedMutation() async throws {
        let scope = CacheScope(userID: "member-1", authorizationScope: "countries-read")
        let oldData = try JSONEncoder().encode([Country(id: 1, name: "Anterior", abbreviation: "AN", isActive: true)])
        let cache = PurgeFailingCache(storedData: oldData)
        let protected = ProtectedCountriesRepository(
            repository: FixtureRepository(),
            cache: cache,
            scopeProvider: ScopeProvider(scope: scope)
        )

        #expect(await protected.cachedCountries()?.map(\.id) == [1])
        _ = try await protected.deactivateCountry(id: 1)
        #expect(await protected.cachedCountries() == nil)
    }

    @Test func evidenceReviewPolicyNeverPersists() async throws {
        let root = temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let cache = ReadCache(directory: root)
        let scope = CacheScope(userID: "member-1", authorizationScope: "reviewer")

        try await cache.save(Data("sensitive".utf8), key: "evidence-review/pending", scope: scope, policy: EvidenceReviewCachePolicy.policy)
        let url = await cache.fileURL(key: "evidence-review/pending", scope: scope)
        #expect(EvidenceReviewCachePolicy.policy == .noStore)
        #expect(FileManager.default.fileExists(atPath: url.path) == false)
    }

    private func temporaryDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }
}

private struct ScopeProvider: CacheScopeProviding {
    let scope: CacheScope?
    func protectedReadCacheScope() async -> CacheScope? { scope }
}

private enum FixtureError: Error, Equatable, Sendable { case failure }
private enum CacheDoubleError: Error, Equatable, Sendable { case cleanupFailed }

private actor FixtureRepository: CountriesRepository {
    let countries: [Country]
    let failsDeactivate: Bool
    let deactivateConflict: Bool
    var listCalls = 0

    init(
        countries: [Country] = [Country(id: 1, name: "México", abbreviation: "MX", isActive: true)],
        failsDeactivate: Bool = false,
        deactivateConflict: Bool = false
    ) {
        self.countries = countries
        self.failsDeactivate = failsDeactivate
        self.deactivateConflict = deactivateConflict
    }

    func listCountries() async throws -> [Country] { listCalls += 1; return countries }
    func createCountry(_ draft: CountryDraft) async throws -> Country { Country(id: 3, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func updateCountry(id: Int, draft: CountryDraft) async throws -> Country { Country(id: id, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func deactivateCountry(id: Int) async throws -> Country {
        if failsDeactivate { throw FixtureError.failure }
        if deactivateConflict {
            throw APIError(kind: .conflict, statusCode: 409, code: "ADMIN_COUNTRY_HAS_ACTIVE_UNIONS", message: "Conflict", fieldViolations: [])
        }
        return Country(id: id, name: "México", abbreviation: "MX", isActive: false)
    }
}

private actor SuspendedCountriesRepository: CountriesRepository {
    let countries: [Country]
    let networkGate: CountriesNetworkGate
    var listCalls = 0

    init(countries: [Country], networkGate: CountriesNetworkGate) {
        self.countries = countries
        self.networkGate = networkGate
    }

    func listCountries() async throws -> [Country] {
        listCalls += 1
        await networkGate.markRequestStarted()
        await networkGate.waitForRelease()
        return countries
    }

    func createCountry(_ draft: CountryDraft) async throws -> Country { Country(id: 3, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func updateCountry(id: Int, draft: CountryDraft) async throws -> Country { Country(id: id, name: draft.name, abbreviation: draft.abbreviation, isActive: draft.isActive) }
    func deactivateCountry(id: Int) async throws -> Country { Country(id: id, name: "México", abbreviation: "MX", isActive: false) }
}

private actor CountriesNetworkGate {
    private var requestStarted = false
    private var released = false
    private var requestWaiters: [CheckedContinuation<Void, Never>] = []
    private var releaseContinuation: CheckedContinuation<Void, Never>?

    func markRequestStarted() {
        requestStarted = true
        requestWaiters.forEach { $0.resume() }
        requestWaiters.removeAll()
    }

    func waitUntilRequestStarts() async {
        guard !requestStarted else { return }
        await withCheckedContinuation { requestWaiters.append($0) }
    }

    func waitForRelease() async {
        guard !released else { return }
        await withCheckedContinuation { releaseContinuation = $0 }
    }

    func release() {
        released = true
        releaseContinuation?.resume()
        releaseContinuation = nil
    }
}

private actor PurgeFailingCache: ProtectedReadCacheStore {
    let storedData: Data

    init(storedData: Data) { self.storedData = storedData }

    func load(key: String, scope: CacheScope, policy: CachePolicy) async throws -> Data? { storedData }
    func save(_ data: Data, key: String, scope: CacheScope, policy: CachePolicy) async throws {}
    func purge(scope: CacheScope) async throws { throw CacheDoubleError.cleanupFailed }
    func purgeAll() async throws { throw CacheDoubleError.cleanupFailed }
}
