import SwiftUI

struct InventoryCategoryDetailView: View {
    let inventoryCategory: InventoryCategory
    let canEdit: Bool
    let canDeactivate: Bool
    let mutationState: MutationState
    let onEdit: () -> Void
    let onDeactivate: () async -> Bool
    @State private var confirmsDeactivation = false

    var body: some View {
        Form {
            if case let .failed(error) = mutationState {
                Section { OperationInlineErrorView(error: error, retry: nil, message: inventoryCategoryConflictMessage(error)) }
            }
            Section("Información") {
                LabeledContent("Nombre", value: inventoryCategory.name)
                LabeledContent("Icono", value: String(inventoryCategory.icon))
                LabeledContent("Estado") { StatusBadge(isActive: inventoryCategory.isActive) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(inventoryCategory.name)
        .accessibilityIdentifier("inventoryCategories-detail-\(inventoryCategory.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit).frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("inventoryCategories-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) { confirmsDeactivation = true }
                    .disabled(!canDeactivate || !inventoryCategory.isActive).frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("inventoryCategories-deactivate")
            }
        }
        .confirmationDialog("¿Desactivar \(inventoryCategory.name)?", isPresented: $confirmsDeactivation, titleVisibility: .visible) {
            Button("Desactivar", role: .destructive) { Task { @MainActor in _ = await onDeactivate() } }
                .accessibilityIdentifier("inventoryCategories-confirm-deactivate")
        } message: { Text("La categoría quedará inactiva y no podrá usarse en nuevos registros.") }
    }
}

func inventoryCategoryConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_INVENTORY_CATEGORY_NAME_CONFLICT": String(localized: "Ya existe una categoría de inventario con ese nombre.")
    case "ADMIN_INVENTORY_CATEGORY_NOT_FOUND": String(localized: "La categoría ya no existe o fue eliminada.")
    default: nil
    }
}
