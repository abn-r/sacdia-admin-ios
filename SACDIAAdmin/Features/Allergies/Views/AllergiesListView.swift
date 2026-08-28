import SwiftUI

struct AllergiesListView: View {
    @Bindable var store: AllergiesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Alergias")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre o descripción")
            .accessibilityIdentifier("allergies-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar alergia", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("allergies-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando alergias…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay alergias",
                message: "No hay alergias disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar alergia" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar las alergias."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar las alergias",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedAllergyID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredAllergies) { allergy in
                    AllergyRowView(allergy: allergy)
                        .tag(allergy.id)
                        .accessibilityIdentifier("allergies-row-\(allergy.id)")
                }
                if !store.allergies.isEmpty, store.filteredAllergies.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre o descripción.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("allergies-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
