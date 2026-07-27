import SwiftUI

struct DistrictDetailView: View {
    let district: District
    let localFieldName: String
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
                        message: districtConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: district.name)
                LabeledContent("Campo local", value: localFieldName)
                LabeledContent("Estado") {
                    StatusBadge(isActive: district.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(district.name)
        .accessibilityIdentifier("districts-detail-\(district.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("districts-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(
                    "Desactivar",
                    systemImage: "trash",
                    role: .destructive
                ) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !district.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("districts-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(district.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("districts-confirm-deactivate")
        } message: {
            Text("El servidor rechazará la operación si existen iglesias activas.")
        }
    }
}

func districtConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_DISTRICT_HAS_ACTIVE_CHURCHES":
        String(
            localized: "No se puede desactivar el distrito mientras existan iglesias activas."
        )
    case "ADMIN_DISTRICT_NAME_CONFLICT":
        String(localized: "Ya existe un distrito con ese nombre.")
    default:
        nil
    }
}
