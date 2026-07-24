import SwiftUI

struct PasswordRecoveryView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: PasswordRecoveryStore

    var body: some View {
        Form {
            Section {
                Text("Te enviaremos instrucciones para restablecer la contraseña. El cambio se completa desde el enlace recibido.")
                    .foregroundStyle(.secondary)

                TextField("Correo electrónico", text: $store.email)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("password-recovery.email")
            }

            Section {
                Button {
                    Task { await store.submit() }
                } label: {
                    if store.state == .submitting {
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 44)
                    } else {
                        Text("Enviar instrucciones")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                .disabled(store.state == .submitting)
                .accessibilityIdentifier("password-recovery.submit")
            }

            if let confirmationMessage = store.confirmationMessage {
                Section {
                    Text(confirmationMessage)
                        .accessibilityLabel(Text(String(localized: "Confirmación: \(confirmationMessage)")))
                        .accessibilityIdentifier("password-recovery.confirmation")
                }
            }

            if let errorMessage = store.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                        .accessibilityLabel(Text(String(localized: "Error: \(errorMessage)")))
                }
            }
        }
        .navigationTitle("Recuperar acceso")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar") {
                    dismiss()
                }
            }
        }
    }
}
