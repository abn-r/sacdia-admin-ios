import SwiftUI

struct DiseaseDetailView: View {
    let disease: Disease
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
                        message: diseaseConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: disease.name)
                if let description = disease.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: disease.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(disease.name)
        .accessibilityIdentifier("diseases-detail-\(disease.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("diseases-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !disease.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("diseases-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(disease.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("diseases-confirm-deactivate")
        } message: {
            Text("La enfermedad quedará inactiva y no podrá usarse en nuevos registros.")
        }
    }
}

func diseaseConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_DISEASE_NAME_CONFLICT":
        String(localized: "Ya existe una enfermedad con ese nombre.")
    case "ADMIN_DISEASE_IN_USE":
        String(localized: "No se puede desactivar porque está en uso por usuarios registrados.")
    default:
        nil
    }
}
