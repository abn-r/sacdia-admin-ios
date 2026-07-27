import Foundation
import Observation

@MainActor
@Observable
final class AppContainer {
    let session: AppSession
    let countriesRepository: any CountriesRepository
    let unionsRepository: any UnionsRepository
    let localFieldsRepository: any LocalFieldsRepository
    let districtsRepository: any DistrictsRepository
    let churchesRepository: any ChurchesRepository
    let reviewRepository: any EvidenceReviewRepository
    let authenticationRepository: any AdminAuthenticationRepository
    let passwordRecoveryRepository: any PasswordRecoveryRepository
    let readCache: any ProtectedReadCacheStore
    let protectedReadCacheGate: ProtectedReadCacheGate
    var sessionCleanupIssue: SessionCleanupIssue?
    private(set) var isRestoringSession = true
    private let sessionCoordinator: SessionCoordinator?
    private let sessionTerminator: any AdminSessionTerminating
    private var pendingCacheScope: CacheScope?
    private var pendingCredentialCleanup = false
    private var didAttemptSessionRestoration = false

    init(
        session: AppSession = AppSession(),
        countriesRepository: (any CountriesRepository)? = nil,
        unionsRepository: (any UnionsRepository)? = nil,
        localFieldsRepository: (any LocalFieldsRepository)? = nil,
        districtsRepository: (any DistrictsRepository)? = nil,
        churchesRepository: (any ChurchesRepository)? = nil,
        reviewRepository: (any EvidenceReviewRepository)? = nil,
        authenticationRepository: (any AdminAuthenticationRepository)? = nil,
        passwordRecoveryRepository: (any PasswordRecoveryRepository)? = nil,
        sessionTerminator: (any AdminSessionTerminating)? = nil,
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

        let resolvedCoordinator: SessionCoordinator?
        let resolvedCountriesRepository: any CountriesRepository
        let resolvedUnionsRepository: any UnionsRepository
        let resolvedLocalFieldsRepository: any LocalFieldsRepository
        let resolvedDistrictsRepository: any DistrictsRepository
        let resolvedChurchesRepository: any ChurchesRepository
        let resolvedReviewRepository: any EvidenceReviewRepository
        let resolvedAuthenticationRepository: any AdminAuthenticationRepository
        let resolvedPasswordRecoveryRepository: any PasswordRecoveryRepository
        let resolvedSessionTerminator: any AdminSessionTerminating

        if let baseURL {
            let client = APIClient(baseURL: baseURL)
            let coordinator = sessionCoordinator ?? SessionCoordinator(credentialStore: KeychainSessionStore())
            let refresher = HTTPAdminSessionRefresher(client: client)
            let authorizedClient = AuthorizedAPIClient(
                client: client,
                session: coordinator,
                refresher: refresher,
                onAuthenticationExpired: { [session] in
                    await session.requestAuthenticationExpiration()
                }
            )

            resolvedCoordinator = coordinator
            resolvedCountriesRepository = countriesRepository
                ?? HTTPCountriesRepository(authorizedClient: authorizedClient)
            resolvedUnionsRepository = unionsRepository
                ?? HTTPUnionsRepository(authorizedClient: authorizedClient)
            resolvedLocalFieldsRepository = localFieldsRepository
                ?? HTTPLocalFieldsRepository(authorizedClient: authorizedClient)
            resolvedDistrictsRepository = districtsRepository
                ?? HTTPDistrictsRepository(authorizedClient: authorizedClient)
            resolvedChurchesRepository = churchesRepository
                ?? HTTPChurchesRepository(authorizedClient: authorizedClient)
            resolvedReviewRepository = reviewRepository
                ?? HTTPEvidenceReviewRepository(client: authorizedClient)
            resolvedAuthenticationRepository = authenticationRepository
                ?? HTTPAdminAuthenticationRepository(
                    client: client,
                    sessionCoordinator: coordinator,
                    refresher: refresher
                )
            resolvedPasswordRecoveryRepository = passwordRecoveryRepository
                ?? HTTPPasswordRecoveryRepository(client: client)
            resolvedSessionTerminator = sessionTerminator
                ?? HTTPAdminSessionTerminator(client: client)
        } else {
            resolvedCoordinator = sessionCoordinator
            resolvedCountriesRepository = countriesRepository ?? UnavailableCountriesRepository()
            resolvedUnionsRepository = unionsRepository ?? UnavailableUnionsRepository()
            resolvedLocalFieldsRepository = localFieldsRepository
                ?? UnavailableLocalFieldsRepository()
            resolvedDistrictsRepository = districtsRepository
                ?? UnavailableDistrictsRepository()
            resolvedChurchesRepository = churchesRepository
                ?? UnavailableChurchesRepository()
            resolvedReviewRepository = reviewRepository ?? UnavailableEvidenceReviewRepository()
            resolvedAuthenticationRepository = authenticationRepository
                ?? UnavailableAdminAuthenticationRepository()
            resolvedPasswordRecoveryRepository = passwordRecoveryRepository
                ?? UnavailablePasswordRecoveryRepository()
            resolvedSessionTerminator = sessionTerminator
                ?? UnavailableAdminSessionTerminator()
        }

        self.sessionCoordinator = resolvedCoordinator
        self.sessionTerminator = resolvedSessionTerminator
        self.countriesRepository = useProtectedCountriesRepository
            ? ProtectedCountriesRepository(
                repository: resolvedCountriesRepository,
                cache: readCache,
                scopeProvider: session,
                gate: protectedReadCacheGate
            )
            : resolvedCountriesRepository
        self.unionsRepository = resolvedUnionsRepository
        self.localFieldsRepository = resolvedLocalFieldsRepository
        self.districtsRepository = resolvedDistrictsRepository
        self.churchesRepository = resolvedChurchesRepository
        self.reviewRepository = resolvedReviewRepository
        self.authenticationRepository = resolvedAuthenticationRepository
        self.passwordRecoveryRepository = resolvedPasswordRecoveryRepository
    }

    func restoreExistingSession() async {
        guard !didAttemptSessionRestoration else { return }
        didAttemptSessionRestoration = true
        defer { isRestoringSession = false }

        do {
            guard let restored = try await authenticationRepository.restoreExistingSession() else {
                return
            }
            await bootstrapAuthenticatedSession(
                userID: restored.userID,
                authorization: restored.authorization
            )
        } catch {
            // Invalid, revoked, or MFA-downgraded sessions stay signed out.
            // Transient failures preserve the Keychain credential for a later explicit login attempt.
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
    func signOut() async {
        let remoteAccessToken = await sessionCoordinator?.currentAccessToken()
        let remoteRefreshCredential = try? await sessionCoordinator?.storedRefreshCredential()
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

        // Runtime logout is explicitly best-effort in the shared web/mobile contract.
        try? await sessionTerminator.terminate(
            accessToken: remoteAccessToken,
            refreshCredential: remoteRefreshCredential
        )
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
