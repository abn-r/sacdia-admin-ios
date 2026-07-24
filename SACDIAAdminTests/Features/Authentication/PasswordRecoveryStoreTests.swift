import Testing
@testable import SACDIAAdmin

struct PasswordRecoveryStoreTests {
    @Test
    @MainActor
    func reportsTheSameConfirmationForAnySubmittedEmail() async {
        let repository = RecordingPasswordRecoveryRepository()
        let store = PasswordRecoveryStore(repository: repository)
        store.email = "person@example.test"

        await store.submit()

        #expect(store.state == .submitted)
        #expect(store.confirmationMessage == PasswordRecoveryStore.nonEnumeratingConfirmation)
        let requestedEmails = await repository.requestedEmails
        #expect(requestedEmails == ["person@example.test"])
    }

    @Test
    @MainActor
    func preservesNonEnumeratingCopyWhenTheServerRejectsTheRequest() async {
        let store = PasswordRecoveryStore(repository: FailingPasswordRecoveryRepository())
        store.email = "unknown@example.test"

        await store.submit()

        #expect(store.state == .failed)
        #expect(store.errorMessage == PasswordRecoveryStore.nonEnumeratingFailure)
    }
}

private actor RecordingPasswordRecoveryRepository: PasswordRecoveryRepository {
    private(set) var requestedEmails: [String] = []

    func requestPasswordReset(email: String) async throws {
        requestedEmails.append(email)
    }
}

private struct FailingPasswordRecoveryRepository: PasswordRecoveryRepository {
    func requestPasswordReset(email: String) async throws {
        throw APIError.invalidResponse(message: "Unexpected response")
    }
}
