import SwiftUI

struct RelationshipTypeDetailView: View {
    let relationshipType: RelationshipType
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
                        message: relationshipTypeConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: relationshipType.name)
                if let description = relationshipType.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: relationshipType.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(relationshipType.name)
        .accessibilityIdentifier("relationship-types-detail-\(relationshipType.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("relationship-types-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !relationshipType.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("relationship-types-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(relationshipType.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("relationship-types-confirm-deactivate")
        } message: {
            Text("El tipo de relación quedará inactivo y no podrá usarse en nuevos registros.")
        }
    }
}

func relationshipTypeConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_RELATIONSHIP_TYPE_NAME_CONFLICT":
        String(localized: "Ya existe un tipo de relación con ese nombre.")
    case "ADMIN_RELATIONSHIP_TYPE_IN_USE":
        String(localized: "No se puede desactivar porque está en uso por representantes legales.")
    default:
        nil
    }
}
