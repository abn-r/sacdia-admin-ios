import SwiftUI

struct AllergyDetailView: View {
    let allergy: Allergy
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
                        message: allergyConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: allergy.name)
                if let description = allergy.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: allergy.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(allergy.name)
        .accessibilityIdentifier("allergies-detail-\(allergy.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("allergies-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !allergy.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("allergies-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(allergy.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("allergies-confirm-deactivate")
        } message: {
            Text("La alergia quedará inactiva y no podrá usarse en nuevos registros.")
        }
    }
}

func allergyConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_ALLERGY_NAME_CONFLICT":
        String(localized: "Ya existe una alergia con ese nombre.")
    case "ADMIN_ALLERGY_IN_USE":
        String(localized: "No se puede desactivar porque está en uso por usuarios registrados.")
    default:
        nil
    }
}
