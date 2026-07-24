import Testing
@testable import SACDIAAdmin

struct AuthenticationBoundaryTests {
    @Test
    func mfaBranchCarriesTheOpaqueChallengeInsteadOfCreatingAnAuthenticatedSession() {
        let challenge = MFAChallenge(preAuthenticationToken: "opaque-pre-auth-token")

        #expect(AdminAuthenticationOutcome.mfaRequired(challenge) != .authenticated)
    }

    @Test
    func unavailableRepositoryFailsClosedUntilAdminContractIsPublished() async {
        let repository = UnavailableAdminAuthenticationRepository()

        await #expect(throws: AdminAuthenticationBoundaryError.contractUnavailable) {
            _ = try await repository.beginLogin(email: "admin@example.test", password: "correct horse battery staple")
        }
    }

    @Test
    @MainActor
    func loginStoreRetainsChallengeAndSuppliesItWhenCompletingMfa() async {
        let repository = MFARequiredRepository()
        let store = LoginStore(repository: repository)
        store.email = "admin@example.test"
        store.password = "correct horse battery staple"

        await store.submit()

        let challenge = await repository.challenge
        #expect(store.state == .mfaRequired)
        #expect(store.mfaChallenge == challenge)

        store.mfaCode = "123456"
        await store.submitMFA(challenge: challenge)

        let completedChallenge = await repository.completedChallenge
        #expect(store.state == .authenticated)
        #expect(completedChallenge == challenge)
    }
}

private actor MFARequiredRepository: AdminAuthenticationRepository {
    let challenge = MFAChallenge(preAuthenticationToken: "opaque-pre-auth-token")
    private(set) var completedChallenge: MFAChallenge?

    func beginLogin(email: String, password: String) async throws -> AdminAuthenticationOutcome {
        .mfaRequired(challenge)
    }

    func completeMFA(challenge: MFAChallenge, code: String) async throws -> AdminAuthenticationOutcome {
        completedChallenge = challenge
        return .authenticated
    }
}
