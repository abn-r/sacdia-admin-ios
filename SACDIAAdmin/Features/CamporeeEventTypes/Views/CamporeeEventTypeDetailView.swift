import SwiftUI

struct CamporeeEventTypeDetailView: View {
    let camporeeEventType: CamporeeEventType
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
                        message: camporeeEventTypeConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Código", value: camporeeEventType.code)
                LabeledContent("Nombre", value: camporeeEventType.name)
                LabeledContent("Orden", value: camporeeEventType.displayOrder.map(String.init) ?? "Sin ordenar")
                if let description = camporeeEventType.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: camporeeEventType.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(camporeeEventType.name)
        .accessibilityIdentifier("camporeeEventTypes-detail-\(camporeeEventType.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("camporeeEventTypes-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !camporeeEventType.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("camporeeEventTypes-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(camporeeEventType.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("camporeeEventTypes-confirm-deactivate")
        } message: {
            Text("El tipo de evento de camporee quedará inactivo y no podrá usarse en nuevos registros.")
        }
    }
}

func camporeeEventTypeConflictMessage(_ error: APIError) -> String? {
    if error.statusCode == 409,
       error.code == "ADMIN_CAMPOREE_EVENT_TYPE_NOT_FOUND" {
        // The backend currently reuses NOT_FOUND for an active-reference conflict.
        return String(localized: "No se puede desactivar porque está en uso por eventos activos.")
    }

    switch error.code {
    case "ADMIN_CAMPOREE_EVENT_TYPE_NAME_CONFLICT":
        String(localized: "Ya existe un tipo de evento de camporee con ese nombre.")
    case "ADMIN_CAMPOREE_EVENT_TYPE_CODE_CONFLICT":
        String(localized: "Ya existe un tipo de evento de camporee con ese código.")
    case "ADMIN_CAMPOREE_EVENT_TYPE_NOT_FOUND":
        String(localized: "El tipo de evento de camporee ya no existe.")
    default:
        nil
    }
}
