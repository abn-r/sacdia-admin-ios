import SwiftUI

struct RelationshipTypesListView: View {
    @Bindable var store: RelationshipTypesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Tipos de relación")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre o descripción")
            .accessibilityIdentifier("relationship-types-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar tipo de relación", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("relationship-types-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando tipos de relación…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay tipos de relación",
                message: "No hay tipos de relación disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar tipo de relación" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los tipos de relación."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los tipos de relación",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedRelationshipTypeID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredRelationshipTypes) { relationshipType in
                    RelationshipTypeRowView(relationshipType: relationshipType)
                        .tag(relationshipType.id)
                        .accessibilityIdentifier("relationship-types-row-\(relationshipType.id)")
                }
                if !store.relationshipTypes.isEmpty, store.filteredRelationshipTypes.isEmpty {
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
            .accessibilityIdentifier("relationship-types-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
