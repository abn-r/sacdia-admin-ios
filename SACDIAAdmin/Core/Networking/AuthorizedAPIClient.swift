import Foundation

/// Auth lifecycle boundary. It retries exactly once only after a server 401 and a coordinated refresh.
struct AuthorizedAPIClient: Sendable {
    let client: APIClient
    let session: SessionCoordinator
    let refresher: any SessionRefreshing
    let onAuthenticationExpired: @Sendable () async -> Void

    init(
        client: APIClient,
        session: SessionCoordinator,
        refresher: any SessionRefreshing,
        onAuthenticationExpired: @escaping @Sendable () async -> Void = {}
    ) {
        self.client = client
        self.session = session
        self.refresher = refresher
        self.onAuthenticationExpired = onAuthenticationExpired
    }

    func execute<Response: Decodable & Sendable>(_ endpoint: APIEndpoint, as type: Response.Type) async throws -> Response {
        let token = try await usableAccessToken()
        do {
            return try await client.execute(endpoint, accessToken: token, as: type)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError where error.kind == .authentication {
            let refreshedToken = try await refreshOrExpire(rejectedAccessToken: token)
            do {
                return try await client.execute(endpoint, accessToken: refreshedToken, as: type)
            } catch let retryError as APIError where retryError.kind == .authentication {
                await onAuthenticationExpired()
                throw retryError
            }
        }
    }

    func executeVoid(_ endpoint: APIEndpoint) async throws {
        let token = try await usableAccessToken()
        do {
            try await client.executeVoid(endpoint, accessToken: token)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError where error.kind == .authentication {
            let refreshedToken = try await refreshOrExpire(rejectedAccessToken: token)
            do {
                try await client.executeVoid(endpoint, accessToken: refreshedToken)
            } catch let retryError as APIError where retryError.kind == .authentication {
                await onAuthenticationExpired()
                throw retryError
            }
        }
    }

    private func usableAccessToken() async throws -> String {
        if let token = await session.currentAccessToken() { return token }
        return try await refreshOrExpire(rejectedAccessToken: nil)
    }

    private func refreshOrExpire(rejectedAccessToken: String?) async throws -> String {
        do {
            return try await session.refresh(
                rejectedAccessToken: rejectedAccessToken,
                using: refresher
            )
        } catch {
            if Self.requiresLocalExpiration(error) {
                await onAuthenticationExpired()
            }
            throw error
        }
    }

    private static func requiresLocalExpiration(_ error: Error) -> Bool {
        if error is SessionCoordinatorError {
            return true
        }
        if let boundaryError = error as? AdminAuthenticationBoundaryError {
            return boundaryError == .mfaReauthenticationRequired
                || boundaryError == .invalidAuthenticationResponse
        }
        guard let apiError = error as? APIError else {
            return false
        }
        return apiError.kind == .authentication || apiError.kind == .permission
    }
}
