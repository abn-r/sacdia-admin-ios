import SwiftUI

struct FinanceCategoriesListView: View {
    @Bindable var store: FinanceCategoriesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Categorías financieras")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre, tipo, icono o descripción")
            .accessibilityIdentifier("financeCategories-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar categoría financiera", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("financeCategories-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando categorías financieras…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay categorías financieras",
                message: "No hay categorías financieras disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar categoría financiera" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar las categorías financieras."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar las categorías financieras",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedFinanceCategoryID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredFinanceCategories) { financeCategory in
                    FinanceCategoryRowView(financeCategory: financeCategory)
                        .tag(financeCategory.id)
                        .accessibilityIdentifier("financeCategories-row-\(financeCategory.id)")
                }
                if !store.financeCategories.isEmpty, store.filteredFinanceCategories.isEmpty {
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
            .accessibilityIdentifier("financeCategories-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
