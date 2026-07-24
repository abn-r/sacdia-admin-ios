import Foundation

protocol AdminAuthenticationRepository: Sendable {
    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome
    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome
    func restoreExistingSession() async throws -> AuthenticatedAdminSession?
}

extension AdminAuthenticationRepository {
    func restoreExistingSession() async throws -> AuthenticatedAdminSession? {
        nil
    }
}

struct UnavailableAdminAuthenticationRepository: AdminAuthenticationRepository {
    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        throw AdminAuthenticationBoundaryError.contractUnavailable
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        throw AdminAuthenticationBoundaryError.contractUnavailable
    }
}

struct HTTPAdminAuthenticationRepository: AdminAuthenticationRepository {
    private let client: APIClient
    private let sessionCoordinator: SessionCoordinator
    private let refresher: any SessionRefreshing

    init(
        client: APIClient,
        sessionCoordinator: SessionCoordinator,
        refresher: (any SessionRefreshing)? = nil
    ) {
        self.client = client
        self.sessionCoordinator = sessionCoordinator
        self.refresher = refresher ?? HTTPAdminSessionRefresher(client: client)
    }

    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        let body = try JSONEncoder().encode(LoginRequest(email: email, password: password))
        let endpoint = APIEndpoint(method: .post, path: "auth/login", body: body)
        let envelope = try await client.execute(endpoint, as: APIEnvelope<LoginResponseDTO>.self)
        let response = envelope.data

        guard AdminRolePolicy.allows(response.user.roles) else {
            throw AdminAuthenticationBoundaryError.administrativeRoleRequired
        }
        guard !response.accessToken.isEmpty else {
            throw AdminAuthenticationBoundaryError.invalidAuthenticationResponse
        }

        let refreshCredential = response.refreshToken.flatMap(Self.refreshCredential)
        if try AccessTokenClaimsDecoder.isMFAPending(response.accessToken) {
            return .mfaRequired(
                MFAChallenge(
                    preAuthenticationToken: response.accessToken,
                    refreshCredential: refreshCredential
                )
            )
        }

        return .authenticated(
            try await establishAuthenticatedSession(
                accessToken: response.accessToken,
                refreshCredential: refreshCredential
            )
        )
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        let body = try JSONEncoder().encode(MFAVerificationRequest(code: code))
        let endpoint = APIEndpoint(method: .post, path: "auth/mfa/verify", body: body)
        let response = try await client.execute(
            endpoint,
            accessToken: challenge.preAuthenticationToken,
            as: MFAVerificationResponse.self
        )

        guard response.verified,
              let accessToken = response.accessToken,
              !accessToken.isEmpty else {
            throw AdminAuthenticationBoundaryError.invalidMFAChallenge
        }

        return .authenticated(
            try await establishAuthenticatedSession(
                accessToken: accessToken,
                refreshCredential: challenge.refreshCredential
            )
        )
    }

    func restoreExistingSession() async throws -> AuthenticatedAdminSession? {
        guard try await sessionCoordinator.storedRefreshCredential() != nil else {
            return nil
        }

        do {
            let accessToken = try await sessionCoordinator.refresh(
                rejectedAccessToken: nil,
                using: refresher
            )
            let refreshCredential = try await sessionCoordinator.storedRefreshCredential()
            return try await establishAuthenticatedSession(
                accessToken: accessToken,
                refreshCredential: refreshCredential
            )
        } catch {
            if Self.mustDiscardStoredSession(after: error) {
                try? await sessionCoordinator.clearSession()
            }
            throw error
        }
    }

    private func establishAuthenticatedSession(
        accessToken: String,
        refreshCredential: RefreshCredential?
    ) async throws -> AuthenticatedAdminSession {
        let endpoint = APIEndpoint(method: .get, path: "auth/me")
        let envelope = try await client.execute(
            endpoint,
            accessToken: accessToken,
            as: APIEnvelope<AdminProfileDTO>.self
        )
        let profile = envelope.data
        let authorization = profile.authorization.context

        guard authorization.canAccessAdministrativePanel else {
            throw AdminAuthenticationBoundaryError.administrativeRoleRequired
        }
        guard !profile.userID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AdminAuthenticationBoundaryError.invalidAuthenticationResponse
        }

        try await sessionCoordinator.establish(
            accessToken: accessToken,
            refreshCredential: refreshCredential
        )

        return AuthenticatedAdminSession(
            userID: profile.userID,
            authorization: authorization
        )
    }

    private static func refreshCredential(_ value: String) -> RefreshCredential? {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.isEmpty ? nil : RefreshCredential(rawValue: normalized)
    }

    private static func mustDiscardStoredSession(after error: Error) -> Bool {
        if let boundaryError = error as? AdminAuthenticationBoundaryError {
            return boundaryError == .administrativeRoleRequired
                || boundaryError == .mfaReauthenticationRequired
        }
        guard let apiError = error as? APIError else {
            return false
        }
        return apiError.kind == .authentication || apiError.kind == .permission
    }
}

struct HTTPAdminSessionRefresher: SessionRefreshing {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal {
        let body = try JSONEncoder().encode(RefreshRequest(refreshToken: refreshCredential.rawValue))
        let endpoint = APIEndpoint(method: .post, path: "auth/refresh", body: body)
        let envelope = try await client.execute(endpoint, as: APIEnvelope<TokenResponseDTO>.self)
        let response = envelope.data

        guard !response.accessToken.isEmpty else {
            throw AdminAuthenticationBoundaryError.invalidAuthenticationResponse
        }
        guard try !AccessTokenClaimsDecoder.isMFAPending(response.accessToken) else {
            throw AdminAuthenticationBoundaryError.mfaReauthenticationRequired
        }

        return SessionRenewal(
            accessToken: response.accessToken,
            refreshCredential: response.refreshToken.flatMap { value in
                let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
                return normalized.isEmpty ? nil : RefreshCredential(rawValue: normalized)
            }
        )
    }
}

protocol AdminSessionTerminating: Sendable {
    func terminate(accessToken: String?, refreshCredential: RefreshCredential?) async throws
}

struct UnavailableAdminSessionTerminator: AdminSessionTerminating {
    func terminate(accessToken: String?, refreshCredential: RefreshCredential?) async throws {}
}

struct HTTPAdminSessionTerminator: AdminSessionTerminating {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func terminate(accessToken: String?, refreshCredential: RefreshCredential?) async throws {
        let body = try JSONEncoder().encode(LogoutRequest(refreshToken: refreshCredential?.rawValue))
        let endpoint = APIEndpoint(method: .post, path: "auth/logout", body: body)
        try await client.executeVoid(endpoint, accessToken: accessToken)
    }
}

protocol PasswordRecoveryRepository: Sendable {
    func requestPasswordReset(email: String) async throws
}

struct UnavailablePasswordRecoveryRepository: PasswordRecoveryRepository {
    func requestPasswordReset(email: String) async throws {
        throw AdminAuthenticationBoundaryError.contractUnavailable
    }
}

struct HTTPPasswordRecoveryRepository: PasswordRecoveryRepository {
    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    func requestPasswordReset(email: String) async throws {
        let body = try JSONEncoder().encode(PasswordResetRequest(email: email))
        let endpoint = APIEndpoint(
            method: .post,
            path: "auth/password/reset-request",
            body: body
        )
        try await client.executeVoid(endpoint)
    }
}

private enum AdminRolePolicy {
    static func allows(_ roles: [String]) -> Bool {
        let normalized = Set(roles.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        })
        return !normalized.intersection(AuthorizationContext.allowedAdministrativeRoles).isEmpty
    }
}

private enum AccessTokenClaimsDecoder {
    private struct Claims: Decodable {
        let mfaPending: Bool?

        enum CodingKeys: String, CodingKey {
            case mfaPending = "mfa_pending"
        }
    }

    static func isMFAPending(_ token: String) throws -> Bool {
        let components = token.split(separator: ".", omittingEmptySubsequences: false)
        guard components.count == 3,
              let payload = decodeBase64URL(String(components[1])),
              let claims = try? JSONDecoder().decode(Claims.self, from: payload) else {
            throw AdminAuthenticationBoundaryError.invalidAuthenticationResponse
        }
        return claims.mfaPending == true
    }

    private static func decodeBase64URL(_ value: String) -> Data? {
        var normalized = value.replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = normalized.count % 4
        guard remainder != 1 else { return nil }
        if remainder > 0 {
            normalized.append(String(repeating: "=", count: 4 - remainder))
        }
        return Data(base64Encoded: normalized)
    }
}

private struct LoginRequest: Encodable, Sendable {
    let email: String
    let password: String
}

private struct RefreshRequest: Encodable, Sendable {
    let refreshToken: String
}

private struct LogoutRequest: Encodable, Sendable {
    let refreshToken: String?
}

private struct PasswordResetRequest: Encodable, Sendable {
    let email: String
}

private struct MFAVerificationRequest: Encodable, Sendable {
    let code: String
}

private struct MFAVerificationResponse: Decodable, Sendable {
    let verified: Bool
    let accessToken: String?
}

private struct LoginResponseDTO: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String?
    let user: LoginUserDTO
}

private struct TokenResponseDTO: Decodable, Sendable {
    let accessToken: String
    let refreshToken: String?
}

private struct LoginUserDTO: Decodable, Sendable {
    let roles: [String]
}

private struct AdminProfileDTO: Decodable, Sendable {
    let userID: String
    let authorization: AuthorizationPayloadDTO

    enum CodingKeys: String, CodingKey {
        case userID = "user_id"
        case authorization
    }
}

private struct AuthorizationPayloadDTO: Decodable, Sendable {
    let grants: AuthorizationGrantsDTO
    let effective: EffectiveAuthorizationDTO

    var context: AuthorizationContext {
        AuthorizationContext(
            permissions: Set(effective.permissions.map(Permission.init(rawValue:))),
            globalRoles: Set(grants.globalRoles.map(\.roleName)),
            clubRoles: Set(grants.clubAssignments.map(\.roleName))
        )
    }
}

private struct AuthorizationGrantsDTO: Decodable, Sendable {
    let globalRoles: [RoleGrantDTO]
    let clubAssignments: [RoleGrantDTO]

    enum CodingKeys: String, CodingKey {
        case globalRoles = "global_roles"
        case clubAssignments = "club_assignments"
    }
}

private struct RoleGrantDTO: Decodable, Sendable {
    let roleName: String

    enum CodingKeys: String, CodingKey {
        case roleName = "role_name"
    }
}

private struct EffectiveAuthorizationDTO: Decodable, Sendable {
    let permissions: [String]
}
