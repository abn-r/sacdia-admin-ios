import SwiftUI

struct MedicineDetailView: View {
    let medicine: Medicine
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
                        message: medicineConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: medicine.name)
                if let description = medicine.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: medicine.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(medicine.name)
        .accessibilityIdentifier("medicines-detail-\(medicine.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("medicines-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !medicine.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("medicines-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(medicine.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("medicines-confirm-deactivate")
        } message: {
            Text("El medicamento quedará inactivo y no podrá usarse en nuevos registros.")
        }
    }
}

func medicineConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_MEDICINE_NAME_CONFLICT":
        String(localized: "Ya existe un medicamento con ese nombre.")
    case "ADMIN_MEDICINE_IN_USE":
        String(localized: "No se puede desactivar porque está en uso por usuarios registrados.")
    default:
        nil
    }
}
