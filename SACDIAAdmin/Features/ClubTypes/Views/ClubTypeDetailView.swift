import SwiftUI

struct ClubTypeDetailView: View {
    let clubType: ClubType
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
                        message: clubTypeConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: clubType.name)
                LabeledContent("Estado") {
                    StatusBadge(isActive: clubType.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(clubType.name)
        .accessibilityIdentifier("club-types-detail-\(clubType.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("club-types-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !clubType.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("club-types-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(clubType.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("club-types-confirm-deactivate")
        } message: {
            Text("El tipo de club quedará inactivo y no podrá usarse en nuevas secciones.")
        }
    }
}

func clubTypeConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_CLUB_TYPE_NAME_CONFLICT":
        String(localized: "Ya existe un tipo de club con ese nombre.")
    case "ADMIN_CLUB_TYPE_IN_USE":
        String(localized: "No se puede desactivar porque tiene secciones activas.")
    default:
        nil
    }
}
