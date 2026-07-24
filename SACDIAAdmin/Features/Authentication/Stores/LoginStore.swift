import Foundation
import Observation

@MainActor
@Observable
final class LoginStore {
    enum State: Equatable {
        case idle
        case submitting
        case mfaRequired
        case authenticated
        case unavailable
        case failed
    }

    var email = ""
    var password = ""
    var mfaCode = ""
    var mfaChallenge: MFAChallenge? {
        didSet {
            if mfaChallenge == nil, state == .mfaRequired {
                mfaCode = ""
                errorMessage = nil
                state = .idle
            }
        }
    }
    private(set) var state: State = .idle
    private(set) var errorMessage: String?
    private(set) var authenticatedSession: AuthenticatedAdminSession?

    private let repository: any AdminAuthenticationRepository

    init(repository: any AdminAuthenticationRepository = UnavailableAdminAuthenticationRepository()) {
        self.repository = repository
    }

    func submit() async {
        guard validateCredentials() else {
            return
        }

        state = .submitting
        errorMessage = nil

        do {
            let outcome = try await repository.beginLogin(email: email.trimmingCharacters(in: .whitespacesAndNewlines), password: password)
            password = ""
            apply(outcome)
        } catch is CancellationError {
            state = .idle
        } catch AdminAuthenticationBoundaryError.contractUnavailable {
            state = .unavailable
            errorMessage = String(localized: "Configura una URL HTTPS válida de la API para iniciar sesión.")
        } catch AdminAuthenticationBoundaryError.administrativeRoleRequired {
            state = .failed
            errorMessage = String(localized: "Esta cuenta no tiene acceso al panel administrativo.")
        } catch {
            state = .failed
            errorMessage = String(localized: "No fue posible iniciar sesión. Verifica los datos e inténtalo nuevamente.")
        }
    }

    func submitMFA(challenge: MFAChallenge) async {
        guard mfaCode.trimmingCharacters(in: .whitespacesAndNewlines).count >= 6 else {
            state = .mfaRequired
            errorMessage = String(localized: "Ingresa el código de verificación completo.")
            return
        }

        guard mfaChallenge == challenge else {
            state = .failed
            errorMessage = String(localized: "La verificación ya no está disponible. Inicia sesión nuevamente.")
            return
        }

        state = .submitting
        errorMessage = nil

        do {
            let outcome = try await repository.completeMFA(
                challenge: challenge,
                code: mfaCode.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            mfaCode = ""
            apply(outcome)
        } catch is CancellationError {
            state = .mfaRequired
        } catch AdminAuthenticationBoundaryError.contractUnavailable {
            state = .unavailable
            errorMessage = String(localized: "Configura una URL HTTPS válida de la API para verificar la sesión.")
        } catch AdminAuthenticationBoundaryError.administrativeRoleRequired {
            state = .failed
            errorMessage = String(localized: "Esta cuenta no tiene acceso al panel administrativo.")
        } catch {
            state = .mfaRequired
            errorMessage = String(localized: "No fue posible verificar el código. Inténtalo nuevamente.")
        }
    }

    private func validateCredentials() -> Bool {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !password.isEmpty else {
            state = .failed
            errorMessage = String(localized: "Ingresa correo electrónico y contraseña.")
            return false
        }

        return true
    }

    private func apply(_ outcome: AdminAuthenticationOutcome) {
        switch outcome {
        case let .authenticated(session):
            mfaChallenge = nil
            authenticatedSession = session
            state = .authenticated
        case let .mfaRequired(challenge):
            authenticatedSession = nil
            state = .mfaRequired
            mfaChallenge = challenge
        }
    }
}
