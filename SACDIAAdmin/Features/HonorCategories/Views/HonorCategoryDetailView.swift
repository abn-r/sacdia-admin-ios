import SwiftUI

struct HonorCategoryDetailView: View {
    let honorCategory: HonorCategory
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
                        message: honorCategoryConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: honorCategory.name)
                if let description = honorCategory.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Icono", value: honorCategory.icon.map(String.init) ?? "Sin icono")
                LabeledContent("Honores") {
                    Text("\(honorCategory.honorsCount)")
                        .accessibilityLabel("\(honorCategory.honorsCount) honores asociados")
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: honorCategory.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(honorCategory.name)
        .accessibilityIdentifier("honor-categories-detail-\(honorCategory.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("honor-categories-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !honorCategory.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("honor-categories-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(honorCategory.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("honor-categories-confirm-deactivate")
        } message: {
            Text("La categoría quedará inactiva. No se puede desactivar mientras tenga honores activos asociados.")
        }
    }
}

func honorCategoryConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_HONOR_CATEGORY_NAME_CONFLICT":
        String(localized: "Ya existe una categoría de honores con ese nombre.")
    case "ADMIN_HONOR_CATEGORY_IN_USE":
        String(localized: "No se puede desactivar porque tiene honores activos asociados.")
    case "ADMIN_HONOR_CATEGORY_NOT_FOUND":
        String(localized: "La categoría de honores ya no existe o no está disponible.")
    default:
        nil
    }
}
