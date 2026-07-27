import SwiftUI

struct PasswordRecoveryView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var store: PasswordRecoveryStore

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xLarge) {
                SacdiaBrandMark(compact: true)

                SacdiaSurface {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.large) {
                        Label("Recupera tu acceso", systemImage: "key.fill")
                            .font(.title3.bold())
                            .foregroundStyle(Color.sacdiaTextPrimary)

                        Text("Te enviaremos instrucciones para restablecer la contraseña. El cambio se completa desde el enlace recibido.")
                            .foregroundStyle(Color.sacdiaTextSecondary)

                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.small) {
                            Text("Correo electrónico")
                                .font(.subheadline.bold())
                            TextField("nombre@correo.com", text: $store.email)
                                .textFieldStyle(SacdiaTextFieldStyle())
                                .textContentType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .autocorrectionDisabled()
                                .accessibilityIdentifier("password-recovery.email")
                        }

                        if let confirmationMessage = store.confirmationMessage {
                            Label(confirmationMessage, systemImage: "checkmark.circle.fill")
                                .foregroundStyle(Color.sacdiaTextPrimary)
                                .padding(DesignTokens.Spacing.medium)
                                .background(Color.sacdiaGreen.opacity(0.2), in: .rect(cornerRadius: DesignTokens.Radius.control))
                                .accessibilityLabel(Text(String(localized: "Confirmación: \(confirmationMessage)")))
                                .accessibilityIdentifier("password-recovery.confirmation")
                        }

                        if let errorMessage = store.errorMessage {
                            Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                                .font(.footnote)
                                .foregroundStyle(Color.sacdiaError)
                                .accessibilityLabel(Text(String(localized: "Error: \(errorMessage)")))
                        }

                        Button {
                            Task { await store.submit() }
                        } label: {
                            if store.state == .submitting {
                                ProgressView()
                                    .tint(Color.sacdiaActionForeground)
                            } else {
                                Text("Enviar instrucciones")
                            }
                        }
                        .buttonStyle(SacdiaPrimaryButtonStyle())
                        .disabled(store.state == .submitting)
                        .accessibilityIdentifier("password-recovery.submit")
                    }
                }
                .frame(maxWidth: 520)
            }
            .frame(maxWidth: .infinity)
            .padding(DesignTokens.screenMargin)
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Recuperar acceso")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cerrar") {
                    dismiss()
                }
            }
        }
    }
}
