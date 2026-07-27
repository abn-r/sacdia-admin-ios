import SwiftUI

struct ChurchDetailView: View {
    let church: Church
    let districtName: String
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
                        message: churchConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: church.name)
                LabeledContent("Distrito", value: districtName)
                LabeledContent("Estado") {
                    StatusBadge(isActive: church.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(church.name)
        .accessibilityIdentifier("churches-detail-\(church.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("churches-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(
                    "Desactivar",
                    systemImage: "trash",
                    role: .destructive
                ) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !church.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("churches-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(church.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("churches-confirm-deactivate")
        } message: {
            Text("La iglesia quedará inactiva.")
        }
    }
}

func churchConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_CHURCH_NAME_CONFLICT":
        String(
            localized: "Ya existe una iglesia con ese nombre en el distrito."
        )
    default:
        nil
    }
}
