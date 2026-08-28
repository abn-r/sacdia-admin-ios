import SwiftUI

struct InventoryCategoriesListView: View {
    @Bindable var store: InventoryCategoriesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Categorías de inventario")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre")
            .accessibilityIdentifier("inventoryCategories-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar categoría", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("inventoryCategories-add")
                }
            }
    }

    @ViewBuilder private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando categorías…").frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(title: "No hay categorías", message: "No hay categorías de inventario disponibles para mostrar.", actionTitle: store.canCreate ? "Agregar categoría" : nil, action: store.canCreate ? onCreate : nil)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(title: "Sin conexión", message: "Conéctate a internet para cargar las categorías.")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(title: "No fue posible cargar las categorías", error: error, retry: { Task { await store.load() } })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedInventoryCategoryID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(error: error, retry: { Task { await store.load() } }, message: nil)
                }
                ForEach(store.filteredInventoryCategories) { category in
                    InventoryCategoryRowView(inventoryCategory: category)
                        .tag(category.id)
                        .accessibilityIdentifier("inventoryCategories-row-\(category.id)")
                }
                if !store.inventoryCategories.isEmpty, store.filteredInventoryCategories.isEmpty {
                    ContentUnavailableView("Sin resultados", systemImage: "magnifyingglass", description: Text("Prueba con otro nombre."))
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("inventoryCategories-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state { ProgressView().padding(DesignTokens.Spacing.small) }
            }
        }
    }
}
