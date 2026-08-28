import SwiftUI

struct ClubIdealDetailView: View {
    let clubIdeal: ClubIdeal
    let clubTypeName: String?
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
                        message: clubIdealConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: clubIdeal.name)
                LabeledContent("Tipo de club", value: clubTypeName ?? "ID \(clubIdeal.clubTypeID)")
                LabeledContent("Orden", value: String(clubIdeal.idealOrder))
                LabeledContent("Estado") {
                    StatusBadge(isActive: clubIdeal.isActive)
                }
            }

            if let ideal = clubIdeal.ideal, !ideal.isEmpty {
                Section("Ideal") {
                    Text(ideal)
                        .foregroundStyle(Color.sacdiaTextPrimary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(clubIdeal.name)
        .accessibilityIdentifier("club-ideals-detail-\(clubIdeal.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("club-ideals-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !clubIdeal.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("club-ideals-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(clubIdeal.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("club-ideals-confirm-deactivate")
        } message: {
            Text("El ideal quedará inactivo y no podrá usarse en nuevas asignaciones.")
        }
    }
}

func clubIdealConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_CLUB_IDEAL_NOT_FOUND":
        String(localized: "El ideal de club ya no está disponible.")
    default:
        nil
    }
}
