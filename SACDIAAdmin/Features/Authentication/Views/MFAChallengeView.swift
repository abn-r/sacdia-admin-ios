import SwiftUI

struct MFAChallengeView: View {
    @Bindable var store: LoginStore
    let challenge: MFAChallenge
    @FocusState private var isCodeFocused: Bool

    var body: some View {
        Form {
            Section {
                Text("La verificación en dos pasos protege las operaciones administrativas.")
                    .foregroundStyle(.secondary)

                TextField("Código de verificación", text: $store.mfaCode)
                    .textContentType(.oneTimeCode)
                    .keyboardType(.numberPad)
                    .frame(minHeight: 44)
                    .focused($isCodeFocused)
                    .accessibilityIdentifier("login.mfa-code")
            }

            Section {
                Button {
                    Task { await store.submitMFA(challenge: challenge) }
                } label: {
                    if store.state == .submitting {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Text("Verificar código")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .disabled(store.state == .submitting)
            }

            if let message = store.errorMessage {
                Section {
                    Text(message)
                        .foregroundStyle(.red)
                        .accessibilityLabel(Text(String(localized: "Error: \(message)")))
                }
            }
        }
        .navigationTitle("Verificación")
        .task {
            isCodeFocused = true
        }
    }
}
