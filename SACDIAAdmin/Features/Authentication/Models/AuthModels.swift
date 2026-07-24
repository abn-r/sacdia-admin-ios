import Foundation

struct AuthenticatedAdminSession: Sendable, Equatable {
    let userID: String
    let authorization: AuthorizationContext
}

struct MFAChallenge: Identifiable, Sendable, Equatable, Hashable {
    let id: UUID
    let preAuthenticationToken: String
    let refreshCredential: RefreshCredential?

    init(
        preAuthenticationToken: String,
        refreshCredential: RefreshCredential? = nil,
        id: UUID = UUID()
    ) {
        self.id = id
        self.preAuthenticationToken = preAuthenticationToken
        self.refreshCredential = refreshCredential
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum AdminAuthenticationOutcome: Sendable, Equatable {
    case authenticated(AuthenticatedAdminSession)
    case mfaRequired(MFAChallenge)
}

enum AdminAuthenticationBoundaryError: Error, Equatable, Sendable, LocalizedError {
    case contractUnavailable
    case administrativeRoleRequired
    case invalidAuthenticationResponse
    case invalidMFAChallenge
    case mfaReauthenticationRequired

    var errorDescription: String? {
        switch self {
        case .contractUnavailable:
            "Administrative authentication requires a valid HTTPS API configuration."
        case .administrativeRoleRequired:
            "The authenticated account does not have access to the administrative panel."
        case .invalidAuthenticationResponse:
            "The authentication response does not match the published SACDIA contract."
        case .invalidMFAChallenge:
            "The multi-factor authentication challenge is invalid or expired."
        case .mfaReauthenticationRequired:
            "The refreshed session requires a new multi-factor authentication challenge."
        }
    }
}
