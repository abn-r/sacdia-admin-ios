import SwiftUI

struct MFAChallengeView: View {
    @Bindable var store: LoginStore
    let challenge: MFAChallenge
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xLarge) {
                SacdiaBrandMark(compact: true)

                SacdiaSurface {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.large) {
                        Label("Verificación en dos pasos", systemImage: "lock.shield.fill")
                            .font(.title3.bold())
                            .foregroundStyle(Color.sacdiaTextPrimary)

                        Text("La verificación protege las operaciones administrativas y confirma que eres tú.")
                            .foregroundStyle(Color.sacdiaTextSecondary)

                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                            Text("Código de verificación")
                                .font(.subheadline.bold())
                            TextField("6 dígitos", text: $store.mfaCode)
                                .textFieldStyle(SacdiaTextFieldStyle())
                                .textContentType(.oneTimeCode)
                                .keyboardType(.numberPad)
                                .focused($isCodeFocused)
                                .accessibilityIdentifier("login.mfa-code")
                        }

                        if let message = store.errorMessage {
                            Label(message, systemImage: "exclamationmark.circle.fill")
                                .font(.footnote)
                                .foregroundStyle(Color.sacdiaError)
                                .accessibilityLabel(Text(String(localized: "Error: \(message)")))
                        }

                        Button {
                            Task { await store.submitMFA(challenge: challenge) }
                        } label: {
                            if store.state == .submitting {
                                ProgressView()
                                    .tint(Color.sacdiaActionForeground)
                            } else {
                                Text("Verificar código")
                            }
                        }
                        .buttonStyle(SacdiaPrimaryButtonStyle())
                        .disabled(store.state == .submitting)
                    }
                }
                .frame(maxWidth: 520)
            }
            .frame(maxWidth: .infinity)
            .padding(DesignTokens.screenMargin)
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Verificación")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            isCodeFocused = true
        }
    }
}
