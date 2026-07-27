import SwiftUI

struct CountryDetailView: View {
    let country: Country
    let canEdit: Bool
    let canDeactivate: Bool
    let mutationState: MutationState
    let onEdit: () -> Void
    let onDeactivate: () async -> Bool
    @State private var confirmsDeactivation = false

    var body: some View {
        Form {
            if case let .failed(error) = mutationState { Section { OperationInlineErrorView(error: error, retry: nil, message: countryConflictMessage(error)) } }
            Section("Información") {
                LabeledContent("Nombre", value: country.name)
                LabeledContent("Abreviatura", value: country.abbreviation)
                LabeledContent("Estado") { StatusBadge(isActive: country.isActive) }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.sacdiaCanvas)
        .tint(Color.sacdiaCoral)
        .navigationTitle(country.name)
        .accessibilityIdentifier("countries-detail-\(country.id)")
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button("Editar", systemImage: "pencil", action: onEdit).disabled(!canEdit).frame(minHeight: DesignTokens.controlMinimumHeight).accessibilityIdentifier("countries-edit") }
            ToolbarItem(placement: .secondaryAction) { Button("Desactivar", systemImage: "trash", role: .destructive) { confirmsDeactivation = true }.disabled(!canDeactivate || !country.isActive).frame(minHeight: DesignTokens.controlMinimumHeight).accessibilityIdentifier("countries-deactivate") }
        }
        .confirmationDialog("¿Desactivar \(country.name)?", isPresented: $confirmsDeactivation, titleVisibility: .visible) {
            Button("Desactivar", role: .destructive) { Task { @MainActor in _ = await onDeactivate() } }
                .accessibilityIdentifier("countries-confirm-deactivate")
        } message: { Text("El servidor rechazará la operación si existen uniones activas.") }
    }
}

private func countryConflictMessage(_ error: APIError) -> String? {
    error.code == "ADMIN_COUNTRY_HAS_ACTIVE_UNIONS"
        ? String(localized: "No se puede desactivar el país mientras existan uniones activas.")
        : nil
}
