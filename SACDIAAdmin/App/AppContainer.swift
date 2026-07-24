import Foundation
import Observation

@MainActor
@Observable
final class AppContainer {
    let session: AppSession
    let countriesRepository: any CountriesRepository
    let reviewRepository: any EvidenceReviewRepository
    let authenticationRepository: any AdminAuthenticationRepository
    let passwordRecoveryRepository: any PasswordRecoveryRepository
    let readCache: any ProtectedReadCacheStore
    let protectedReadCacheGate: ProtectedReadCacheGate
    var sessionCleanupIssue: SessionCleanupIssue?
    private let sessionCoordinator: SessionCoordinator?
    private var pendingCacheScope: CacheScope?
    private var pendingCredentialCleanup = false

    init(
        session: AppSession = AppSession(),
        countriesRepository: any CountriesRepository = UnavailableCountriesRepository(),
        reviewRepository: any EvidenceReviewRepository = UnavailableEvidenceReviewRepository(),
        authenticationRepository: any AdminAuthenticationRepository = UnavailableAdminAuthenticationRepository(),
        passwordRecoveryRepository: (any PasswordRecoveryRepository)? = nil,
        readCache: (any ProtectedReadCacheStore)? = nil,
        protectedReadCacheGate: ProtectedReadCacheGate = ProtectedReadCacheGate(),
        sessionCoordinator: SessionCoordinator? = nil,
        useProtectedCountriesRepository: Bool = true,
        baseURL: URL? = nil
    ) {
        self.session = session
        let readCache = readCache ?? ReadCache(directory: Self.defaultCacheDirectory)
        self.readCache = readCache
        self.protectedReadCacheGate = protectedReadCacheGate
        self.sessionCoordinator = sessionCoordinator
        self.countriesRepository = useProtectedCountriesRepository
            ? ProtectedCountriesRepository(
                repository: countriesRepository,
                cache: readCache,
                scopeProvider: session,
                gate: protectedReadCacheGate
            )
            : countriesRepository
        self.reviewRepository = reviewRepository
        self.authenticationRepository = authenticationRepository
        if let passwordRecoveryRepository {
            self.passwordRecoveryRepository = passwordRecoveryRepository
        } else if let baseURL {
            self.passwordRecoveryRepository = HTTPPasswordRecoveryRepository(client: APIClient(baseURL: baseURL))
        } else {
            self.passwordRecoveryRepository = UnavailablePasswordRecoveryRepository()
        }
    }

    /// This is the only production session bootstrap path that enables protected read caching.
    /// A missing verified user ID remains fail-closed and leaves the cache scope nil.
    func bootstrapAuthenticatedSession(userID: String?, authorization: AuthorizationContext) async {
        await transitionAuthenticatedSession(
            authorization: authorization,
            cacheScope: AppSession.makeCacheScope(userID: userID, authorization: authorization)
        )
    }

    /// Use when a refreshed authorization grant changes roles or permissions for the same account.
    func synchronizeAuthorization(userID: String?, authorization: AuthorizationContext) async {
        await transitionAuthenticatedSession(
            authorization: authorization,
            cacheScope: AppSession.makeCacheScope(userID: userID, authorization: authorization)
        )
    }

    /// Test and preview boundary: callers may inject an explicit verified scope without inventing one.
    func bootstrapAuthenticatedSession(authorization: AuthorizationContext, cacheScope: CacheScope?) async {
        await transitionAuthenticatedSession(authorization: authorization, cacheScope: cacheScope)
    }

    /// Clears protected files while the old scope is still known, then clears credentials and UI state.
    /// There is intentionally no remote logout endpoint because no such iOS contract is published.
    func signOut() async {
        let oldScope = session.cacheScope
        let cacheWasPurged = await purgeCache(scope: oldScope)
        pendingCacheScope = cacheWasPurged ? nil : oldScope

        var credentialWasCleared = true
        if let sessionCoordinator {
            do {
                try await sessionCoordinator.clearSession()
            } catch {
                credentialWasCleared = false
            }
        }
        pendingCredentialCleanup = !credentialWasCleared
        session.signOut()
        updateCleanupIssue(cacheWasPurged: cacheWasPurged, credentialWasCleared: credentialWasCleared)
    }

    /// Retries only the local cleanup that failed during logout; no remote endpoint is invoked.
    func retrySessionCleanup() async {
        let cacheWasPurged = await purgeCache(scope: pendingCacheScope)
        if cacheWasPurged { pendingCacheScope = nil }

        var credentialWasCleared = !pendingCredentialCleanup
        if pendingCredentialCleanup, let sessionCoordinator {
            do {
                try await sessionCoordinator.clearSession()
                credentialWasCleared = true
                pendingCredentialCleanup = false
            } catch {
                credentialWasCleared = false
            }
        }
        updateCleanupIssue(cacheWasPurged: cacheWasPurged, credentialWasCleared: credentialWasCleared)
    }

    private func transitionAuthenticatedSession(authorization: AuthorizationContext, cacheScope: CacheScope?) async {
        let oldScope = session.cacheScope
        if oldScope != cacheScope {
            let cacheWasPurged = await purgeCache(scope: oldScope)
            if !cacheWasPurged {
                pendingCacheScope = oldScope
                updateCleanupIssue(cacheWasPurged: false, credentialWasCleared: !pendingCredentialCleanup)
            }
        }
        session.establishAuthorizedSession(authorization, cacheScope: cacheScope)
    }

    private func purgeCache(scope: CacheScope?) async -> Bool {
        guard let scope else { return true }
        await protectedReadCacheGate.invalidate(scope: scope)
        do {
            try await readCache.purge(scope: scope)
            return true
        } catch {
            // If a scoped purge cannot complete, remove the protected cache root rather than retain
            // files that could belong to a revoked account or authorization grant.
            do {
                try await readCache.purgeAll()
                return true
            } catch {
                return false
            }
        }
    }

    private func updateCleanupIssue(cacheWasPurged: Bool, credentialWasCleared: Bool) {
        var components = Set<SessionCleanupIssue.Component>()
        if !cacheWasPurged { components.insert(.protectedCache) }
        if !credentialWasCleared { components.insert(.credentials) }
        sessionCleanupIssue = components.isEmpty ? nil : SessionCleanupIssue(components: components)
    }

    private static var defaultCacheDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SACDIAAdmin/ProtectedReadCache", isDirectory: true)
    }
}

struct SessionCleanupIssue: Equatable, Sendable {
    enum Component: Hashable, Sendable {
        case protectedCache
        case credentials
    }

    let components: Set<Component>

    var message: String {
        String(localized: "No fue posible completar la limpieza local. Reintenta antes de cerrar la aplicación.")
    }
}
