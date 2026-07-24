import Foundation

struct MFAChallenge: Identifiable, Sendable, Equatable, Hashable {
    let id: UUID
    let preAuthenticationToken: String

    init(preAuthenticationToken: String, id: UUID = UUID()) {
        self.id = id
        self.preAuthenticationToken = preAuthenticationToken
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum AdminAuthenticationOutcome: Sendable, Equatable {
    case authenticated
    case mfaRequired(MFAChallenge)
}

enum AdminAuthenticationBoundaryError: Error, Equatable, Sendable, LocalizedError {
    case contractUnavailable

    var errorDescription: String? {
        "Administrative authentication is unavailable until its public iOS contract is published."
    }
}
