import Foundation

protocol AdminAuthenticationRepository: Sendable {
    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome
    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome
}

struct UnavailableAdminAuthenticationRepository: AdminAuthenticationRepository {
    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        throw AdminAuthenticationBoundaryError.contractUnavailable
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        throw AdminAuthenticationBoundaryError.contractUnavailable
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

private struct PasswordResetRequest: Encodable, Sendable {
    let email: String
}
