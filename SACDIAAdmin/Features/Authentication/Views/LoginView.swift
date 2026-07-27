import SwiftUI

struct LoginView: View {
    private enum SheetDestination: Identifiable {
        case passwordRecovery

        var id: String { "password-recovery" }
    }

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

        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xLarge) {
                SacdiaBrandMark()
                    .padding(.top, DesignTokens.Spacing.xLarge)

                VStack(spacing: DesignTokens.Spacing.small) {
                    Text("Tu centro de operaciones")
                        .font(.title2.bold())
                        .foregroundStyle(Color.sacdiaTextPrimary)
                    Text("Gestiona catálogos y revisiones con los mismos permisos del panel SACDIA.")
                        .font(.body)
                        .foregroundStyle(Color.sacdiaTextSecondary)
                        .multilineTextAlignment(.center)
                }

                SacdiaSurface {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.large) {
                        Text("Acceso administrativo")
                            .font(.headline)
                            .foregroundStyle(Color.sacdiaTextPrimary)

                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                            Text("Correo electrónico")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.sacdiaTextPrimary)
                            TextField("nombre@correo.com", text: $store.email)
                                .textFieldStyle(SacdiaTextFieldStyle())
                                .textContentType(.username)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled()
                                .accessibilityIdentifier("login.email")
                        }

                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                            Text("Contraseña")
                                .font(.subheadline.bold())
                                .foregroundStyle(Color.sacdiaTextPrimary)
                            SecureField("Ingresa tu contraseña", text: $store.password)
                                .textFieldStyle(SacdiaTextFieldStyle())
                                .textContentType(.password)
                                .accessibilityIdentifier("login.password")
                        }

                        if let message = store.errorMessage {
                            Label(message, systemImage: "exclamationmark.circle.fill")
                                .font(.footnote)
                                .foregroundStyle(Color.sacdiaError)
                                .accessibilityLabel(Text(String(localized: "Error: \(message)")))
                                .accessibilityIdentifier("login.error")
                        }

                        Button {
                            Task { await store.submit() }
                        } label: {
                            if store.state == .submitting {
                                ProgressView()
                                    .tint(Color.sacdiaActionForeground)
                            } else {
                                Text("Iniciar sesión")
                            }
                        }
                        .buttonStyle(SacdiaPrimaryButtonStyle())
                        .disabled(store.state == .submitting)
                        .accessibilityHint("Inicia sesión con tu cuenta administrativa SACDIA.")
                        .accessibilityIdentifier("login.submit")

                        Button("¿Olvidaste tu contraseña?") {
                            sheet = .passwordRecovery
                        }
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.sacdiaTextPrimary)
                        .frame(maxWidth: .infinity, minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("login.password-recovery")
                    }
                }
                .frame(maxWidth: 520)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DesignTokens.screenMargin)
            .padding(.bottom, DesignTokens.Spacing.xxLarge)
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Acceso")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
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

#Preview {
    NavigationStack {
        LoginView()
    }
}
