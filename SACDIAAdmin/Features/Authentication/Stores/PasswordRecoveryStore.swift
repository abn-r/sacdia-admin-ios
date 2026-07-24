import Foundation
import Observation

@MainActor
@Observable
final class PasswordRecoveryStore {
    enum State: Equatable {
        case idle
        case submitting
        case submitted
        case failed
    }

    static let nonEnumeratingConfirmation = String(localized: "Si existe una cuenta con ese correo, recibirás instrucciones para restablecer la contraseña.")
    static let nonEnumeratingFailure = String(localized: "No pudimos procesar la solicitud. Inténtalo más tarde o contacta a soporte.")

    var email = ""
    private(set) var state: State = .idle
    private(set) var confirmationMessage: String?
    private(set) var errorMessage: String?

    private let repository: any PasswordRecoveryRepository

    init(repository: any PasswordRecoveryRepository) {
        self.repository = repository
    }

    func submit() async {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            state = .failed
            errorMessage = String(localized: "Ingresa tu correo electrónico.")
            return
        }

        state = .submitting
        confirmationMessage = nil
        errorMessage = nil

        do {
            try await repository.requestPasswordReset(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
            state = .submitted
            confirmationMessage = Self.nonEnumeratingConfirmation
        } catch is CancellationError {
            state = .idle
        } catch {
            state = .failed
            errorMessage = Self.nonEnumeratingFailure
        }
    }
}
