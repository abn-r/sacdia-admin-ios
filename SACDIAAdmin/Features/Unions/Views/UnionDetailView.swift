import SwiftUI

struct UnionDetailView: View {
    let union: Union
    let countryName: String
    let divisionName: String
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
                        message: unionConflictMessage(error)
                    )
                }
            }

            Section("Información") {
                LabeledContent("Nombre", value: union.name)
                LabeledContent("Abreviatura", value: union.abbreviation)
                LabeledContent("País", value: countryName)
                LabeledContent("División", value: divisionName)
                LabeledContent("Estado") {
                    StatusBadge(isActive: union.isActive)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(union.name)
        .accessibilityIdentifier("unions-detail-\(union.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Editar", systemImage: "pencil", action: onEdit)
                    .disabled(!canEdit)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("unions-edit")
            }
            ToolbarItem(placement: .secondaryAction) {
                Button(
                    "Desactivar",
                    systemImage: "trash",
                    role: .destructive
                ) {
                    confirmsDeactivation = true
                }
                .disabled(!canDeactivate || !union.isActive)
                .frame(minHeight: DesignTokens.controlMinimumHeight)
                .accessibilityIdentifier("unions-deactivate")
            }
        }
        .confirmationDialog(
            "¿Desactivar \(union.name)?",
            isPresented: $confirmsDeactivation,
            titleVisibility: .visible
        ) {
            Button("Desactivar", role: .destructive) {
                Task { @MainActor in
                    _ = await onDeactivate()
                }
            }
            .accessibilityIdentifier("unions-confirm-deactivate")
        } message: {
            Text("El servidor rechazará la operación si existen campos locales activos.")
        }
    }
}

func unionConflictMessage(_ error: APIError) -> String? {
    switch error.code {
    case "ADMIN_UNION_HAS_ACTIVE_LOCAL_FIELDS":
        String(localized: "No se puede desactivar la unión mientras existan campos locales activos.")
    case "ADMIN_UNION_NAME_CONFLICT":
        String(localized: "Ya existe una unión con ese nombre.")
    case "ADMIN_UNION_ABBREVIATION_CONFLICT":
        String(localized: "Ya existe una unión con esa abreviatura.")
    default:
        nil
    }
}
