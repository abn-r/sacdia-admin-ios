import Foundation
import Observation

@MainActor
@Observable
final class AppSession {
    enum Phase: Equatable {
        case signedOut
        case authenticated
    }

    var phase: Phase = .signedOut
    var selectedRoute: AppRoute = .dashboard
    var authorization: AuthorizationContext = .unavailable
    var networkAvailability: NetworkAvailability = .online
    private(set) var cacheScope: CacheScope?
    private(set) var authenticationExpirationRequested = false

    var isAuthorized: Bool {
        phase == .authenticated
    }

    var visibleRoutes: [AppRoute] {
        AppRoute.visible(for: authorization)
    }

    /// The authentication bootstrap supplies a verified user identifier. Without it, persistence is
    /// disabled even when the app can render an authenticated shell.
    func establishAuthorizedSession(_ authorization: AuthorizationContext, cacheScope: CacheScope? = nil) {
        self.authorization = authorization
        self.cacheScope = cacheScope
        phase = .authenticated
        normalizeSelectedRoute()
    }

    func signOut() {
        phase = .signedOut
        authorization = .unavailable
        cacheScope = nil
        authenticationExpirationRequested = false
        selectedRoute = .dashboard
    }

    func requestAuthenticationExpiration() {
        authenticationExpirationRequested = true
    }

    func normalizeSelectedRoute() {
        guard visibleRoutes.contains(selectedRoute) else {
            selectedRoute = .dashboard
            return
        }
    }

    static func makeCacheScope(userID: String?, authorization: AuthorizationContext) -> CacheScope? {
        guard let userID = userID?.trimmingCharacters(in: .whitespacesAndNewlines), !userID.isEmpty else {
            return nil
        }
        guard !authorization.permissions.isEmpty || !authorization.allRoles.isEmpty else {
            return nil
        }
        let permissions = authorization.permissions.map(\.rawValue).sorted().joined(separator: ",")
        let roles = authorization.allRoles.sorted().joined(separator: ",")
        return CacheScope(userID: userID, authorizationScope: "permissions=\(permissions);roles=\(roles)")
    }
}

extension AppSession: CacheScopeProviding {
    func protectedReadCacheScope() async -> CacheScope? {
        cacheScope
    }
}
