import SwiftUI

struct ActivityTypeDetailView: View {
    let activityType: ActivityType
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
                        message: activityTypeConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Código", value: activityType.code)
                LabeledContent("Nombre", value: activityType.name)
                if let description = activityType.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: activityType.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(activityType.name)
        .accessibilityIdentifier("activityTypes-detail-\(activityType.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("activityTypes-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !activityType.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("activityTypes-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(activityType.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("activityTypes-confirm-deactivate")
        } message: {
            Text("El tipo de actividad quedará inactivo y no podrá usarse en nuevos registros.")
        }
    }
}

func activityTypeConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_ACTIVITY_TYPE_NAME_CONFLICT":
        String(localized: "Ya existe un tipo de actividad con ese nombre.")
    case "ADMIN_ACTIVITY_TYPE_CODE_CONFLICT":
        String(localized: "Ya existe un tipo de actividad con ese código.")
    case "ADMIN_ACTIVITY_TYPE_IN_USE":
        String(localized: "No se puede desactivar porque está en uso por actividades activas.")
    default:
        nil
    }
}
