import SwiftUI

struct FinanceCategoryDetailView: View {
    let financeCategory: FinanceCategory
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
                        message: financeCategoryConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: financeCategory.name)
                LabeledContent("Tipo", value: financeCategory.typeTitle)
                LabeledContent("Icono", value: String(financeCategory.icon))
                if let description = financeCategory.description, !description.isEmpty {
                    LabeledContent("Descripción") {
                        Text(description)
                            .multilineTextAlignment(.trailing)
                    }
                }
                LabeledContent("Estado") {
                    StatusBadge(isActive: financeCategory.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(financeCategory.name)
        .accessibilityIdentifier("financeCategories-detail-\(financeCategory.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("financeCategories-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button("Desactivar", systemImage: "trash", role: .destructive) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !financeCategory.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("financeCategories-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(financeCategory.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("financeCategories-confirm-deactivate")
        } message: {
            Text("La categoría quedará inactiva y no podrá usarse en nuevos registros.")
        }
    }
}

func financeCategoryConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_FINANCE_CATEGORY_NAME_CONFLICT":
        String(localized: "Ya existe una categoría financiera con ese nombre y tipo.")
    case "ADMIN_FINANCE_CATEGORY_NOT_FOUND":
        String(localized: "La categoría financiera ya no existe o no está disponible.")
    default:
        nil
    }
}
