import SwiftUI

struct LoginView: View {
    @State private var store: LoginStore
    @State private var sheet: SheetDestination?
    private let passwordRecoveryRepository: any PasswordRecoveryRepository
    private let onAuthenticated: (AuthenticatedAdminSession) -> Void

    init(
        store: LoginStore = LoginStore(),
        passwordRecoveryRepository: any PasswordRecoveryRepository = UnavailablePasswordRecoveryRepository(),
        onAuthenticated: @escaping (AuthenticatedAdminSession) -> Void = { _ in }
    ) {
        _store = State(initialValue: store)
        self.passwordRecoveryRepository = passwordRecoveryRepository
        self.onAuthenticated = onAuthenticated
    }

    var body: some View {
        @Bindable var store = store

        Form {
            Section {
                TextField("Correo electrónico", text: $store.email)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("login.email")

                SecureField("Contraseña", text: $store.password)
                    .textContentType(.password)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("login.password")
            } header: {
                Text("Acceso administrativo")
            } footer: {
                Text("Usa las mismas credenciales y permisos del panel administrativo SACDIA.")
            }

            Section {
                Button {
                    Task { await store.submit() }
                } label: {
                    if store.state == .submitting {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Text("Iniciar sesión")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .disabled(store.state == .submitting)
                .accessibilityHint("Inicia sesión con tu cuenta administrativa SACDIA.")
                .accessibilityIdentifier("login.submit")

                Button("¿Olvidaste tu contraseña?") {
                    sheet = .passwordRecovery
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("login.password-recovery")
            }

            if let message = store.errorMessage {
                Section {
                    Text(message)
                        .foregroundStyle(.red)
                        .accessibilityLabel(Text(String(localized: "Error: \(message)")))
                        .accessibilityIdentifier("login.error")
                }
            }
        }
        .navigationTitle("SACDIA Admin")
        .onChange(of: store.state) { _, state in
            if state == .authenticated, let session = store.authenticatedSession {
                onAuthenticated(session)
            }
        }
        .navigationDestination(item: $store.mfaChallenge) { challenge in
            MFAChallengeView(store: store, challenge: challenge)
        }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .passwordRecovery:
                NavigationStack {
                    PasswordRecoveryView(store: PasswordRecoveryStore(repository: passwordRecoveryRepository))
                }
            }
        }
    }
}

private enum SheetDestination: Identifiable {
    case passwordRecovery

    var id: String {
        "password-recovery"
    }
}

#Preview {
    NavigationStack {
        LoginView()
    }
}
