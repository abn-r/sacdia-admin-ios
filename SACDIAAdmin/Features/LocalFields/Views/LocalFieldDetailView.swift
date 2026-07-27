import SwiftUI

struct LocalFieldDetailView: View {
    let localField: LocalField
    let unionName: String
    let canEdit: Bool
    let canDeactivate: Bool
    let mutationState: MutationState
    let onEdit: () -> Void
    let onDeactivate: () async -> Bool
    @State private var confirmsDeactivation = false

    var body: some View {
        Form {
            if case let .failed(error) = mutationState {
                Section {
                    OperationInlineErrorView(
                        error: error,
                        retry: nil,
                        message: localFieldConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: localField.name)
                LabeledContent("Abreviatura", value: localField.abbreviation)
                LabeledContent("Unión", value: unionName)
                LabeledContent("Estado") {
                    StatusBadge(isActive: localField.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(localField.name)
        .accessibilityIdentifier("local-fields-detail-\(localField.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("local-fields-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(
                    "Desactivar",
                    systemImage: "trash",
                    role: .destructive
                ) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !localField.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("local-fields-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(localField.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("local-fields-confirm-deactivate")
        } message: {
            Text("El servidor rechazará la operación si existen distritos activos.")
        }
    }
}

func localFieldConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_LOCAL_FIELD_HAS_ACTIVE_DISTRICTS":
        String(localized: "No se puede desactivar el campo local mientras existan distritos activos.")
    case "ADMIN_LOCAL_FIELD_NAME_CONFLICT":
        String(localized: "Ya existe un campo local con ese nombre.")
    case "ADMIN_LOCAL_FIELD_ABBREVIATION_CONFLICT":
        String(localized: "Ya existe un campo local con esa abreviatura.")
    default:
        nil
    }
}
