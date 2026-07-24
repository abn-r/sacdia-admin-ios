import Foundation

/// Decorates only the immutable countries list with protected stale-while-revalidate storage.
/// All country mutations stay network-only and invalidate this list only after server success.
protocol CountriesReadCache: CountriesRepository {
    func cachedCountries() async -> [Country]?
    func invalidateCountriesCache() async
}

struct ProtectedCountriesRepository: CountriesReadCache {
    private let repository: any CountriesRepository
    private let cache: any ProtectedReadCacheStore
    private let scopeProvider: any CacheScopeProviding
    private let policy: CachePolicy
    private let gate: ProtectedReadCacheGate

    init(
        repository: any CountriesRepository,
        cache: any ProtectedReadCacheStore,
        scopeProvider: any CacheScopeProviding,
        policy: CachePolicy = .protectedCountriesRead,
        gate: ProtectedReadCacheGate = ProtectedReadCacheGate()
    ) {
        self.repository = repository
        self.cache = cache
        self.scopeProvider = scopeProvider
        self.policy = policy
        self.gate = gate
    }

    func cachedCountries() async -> [Country]? {
        guard let scope = await scopeProvider.protectedReadCacheScope() else { return nil }
        guard await gate.canRead(scope: scope, key: CountriesReadCacheKey.list) else { return nil }
        do {
            guard let data = try await cache.load(key: CountriesReadCacheKey.list, scope: scope, policy: policy) else {
                return nil
            }
            guard let countries = try? JSONDecoder().decode([Country].self, from: data) else {
                await gate.invalidate(scope: scope, key: CountriesReadCacheKey.list)
                do {
                    try await cache.purge(scope: scope)
                } catch {
                    await gate.recordPurgeFailure(scope: scope, key: CountriesReadCacheKey.list)
                }
                return nil
            }
            guard await gate.canRead(scope: scope, key: CountriesReadCacheKey.list) else { return nil }
            return countries
        } catch {
            return nil
        }
    }

    func listCountries() async throws -> [Country] {
        let requestScope = await scopeProvider.protectedReadCacheScope()
        let requestToken: Int? = if let requestScope {
            await gate.token(for: requestScope)
        } else {
            nil
        }
        let countries = try await repository.listCountries()
        await store(countries, requestScope: requestScope, requestToken: requestToken)
        return countries
    }

    func createCountry(_ draft: CountryDraft) async throws -> Country {
        let requestScope = await scopeProvider.protectedReadCacheScope()
        let country = try await repository.createCountry(draft)
        await invalidateCountriesCache(scope: requestScope)
        return country
    }

    func updateCountry(id: Country.ID, draft: CountryDraft) async throws -> Country {
        let requestScope = await scopeProvider.protectedReadCacheScope()
        let country = try await repository.updateCountry(id: id, draft: draft)
        await invalidateCountriesCache(scope: requestScope)
        return country
    }

    func deactivateCountry(id: Country.ID) async throws -> Country {
        let requestScope = await scopeProvider.protectedReadCacheScope()
        let country = try await repository.deactivateCountry(id: id)
        await invalidateCountriesCache(scope: requestScope)
        return country
    }

    func invalidateCountriesCache() async {
        await invalidateCountriesCache(scope: await scopeProvider.protectedReadCacheScope())
    }

    private func invalidateCountriesCache(scope: CacheScope?) async {
        guard let scope else { return }
        await gate.invalidate(scope: scope, key: CountriesReadCacheKey.list)
        do {
            try await cache.purge(scope: scope)
        } catch {
            await gate.recordPurgeFailure(scope: scope, key: CountriesReadCacheKey.list)
        }
    }

    private func store(_ countries: [Country], requestScope: CacheScope?, requestToken: Int?) async {
        let currentScope = await scopeProvider.protectedReadCacheScope()
        guard let requestScope,
              let requestToken,
              requestScope == currentScope,
              let replacementToken = await gate.beginFreshWrite(
                  scope: requestScope,
                  key: CountriesReadCacheKey.list,
                  expectedToken: requestToken
              ) else {
            return
        }
        let scope = requestScope
        do {
            let data = try JSONEncoder().encode(countries)
            try await cache.save(data, key: CountriesReadCacheKey.list, scope: scope, policy: policy)
            await gate.rehabilitate(scope: scope, key: CountriesReadCacheKey.list, token: replacementToken)
        } catch {
            await gate.recordWriteFailure(scope: scope, key: CountriesReadCacheKey.list)
        }
    }
}

/// A failed filesystem cleanup must never revive an old list. This gate is shared by the concrete
/// decorator and the app lifecycle; a successful remote replacement is the only rehabilitation.
actor ProtectedReadCacheGate {
    private struct Entry: Hashable, Sendable {
        let scope: CacheScope
        let key: String
    }

    private var invalidated = Set<Entry>()
    private var invalidatedScopes = Set<CacheScope>()
    private var scopeTokens: [CacheScope: Int] = [:]
    private var purgeFailures = Set<Entry>()
    private var writeFailures = Set<Entry>()

    func canRead(scope: CacheScope, key: String) -> Bool {
        let entry = Entry(scope: scope, key: key)
        return !invalidatedScopes.contains(scope) && !invalidated.contains(entry)
    }

    func invalidate(scope: CacheScope, key: String) {
        advanceToken(for: scope)
        invalidated.insert(Entry(scope: scope, key: key))
    }

    func invalidate(scope: CacheScope) {
        advanceToken(for: scope)
        invalidatedScopes.insert(scope)
    }

    func token(for scope: CacheScope) -> Int {
        scopeTokens[scope, default: 0]
    }

    func beginFreshWrite(scope: CacheScope, key: String, expectedToken: Int) -> Int? {
        guard token(for: scope) == expectedToken else { return nil }
        invalidate(scope: scope, key: key)
        return token(for: scope)
    }

    func rehabilitate(scope: CacheScope, key: String, token: Int) {
        guard self.token(for: scope) == token else { return }
        let entry = Entry(scope: scope, key: key)
        invalidatedScopes.remove(scope)
        invalidated.remove(entry)
        purgeFailures.remove(entry)
        writeFailures.remove(entry)
    }

    func recordPurgeFailure(scope: CacheScope, key: String) {
        purgeFailures.insert(Entry(scope: scope, key: key))
    }

    func recordWriteFailure(scope: CacheScope, key: String) {
        writeFailures.insert(Entry(scope: scope, key: key))
    }

    private func advanceToken(for scope: CacheScope) {
        scopeTokens[scope, default: 0] += 1
    }
}

enum CountriesReadCacheKey {
    /// The endpoint has no supported query parameters today. Sorting an empty query still yields a
    /// canonical key and makes future normalized query additions deterministic.
    static let list = make(endpoint: "/admin/countries", query: [:])

    static func make(endpoint: String, query: [String: String]) -> String {
        let normalizedQuery = query
            .sorted { $0.key == $1.key ? $0.value < $1.value : $0.key < $1.key }
            .map { "\($0.key)=\($0.value)" }
            .joined(separator: "&")
        return "GET \(endpoint)?\(normalizedQuery)"
    }
}
