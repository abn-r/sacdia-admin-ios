import SwiftUI

struct HonorCategoriesListView: View {
    @Bindable var store: HonorCategoriesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Categorías de honores")
            .searchable(text: $store.searchText, prompt: "Buscar por nombre")
            .onSubmit(of: .search) {
                Task { await store.submitSearch() }
            }
            .accessibilityIdentifier("honor-categories-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar categoría", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("honor-categories-add")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button("Actualizar", systemImage: "arrow.clockwise") {
                        Task { await store.refresh() }
                    }
                    .disabled(!store.canRead || store.networkAvailability == .offline)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("honor-categories-refresh")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando categorías de honores…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay categorías de honores",
                message: store.normalizedSearch == nil
                    ? "No hay categorías disponibles para mostrar."
                    : "No hay categorías que coincidan con la búsqueda.",
                actionTitle: store.canCreate ? "Agregar categoría" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar las categorías de honores."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar las categorías de honores",
                error: error,
                retry: { Task { await store.refresh() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedHonorCategoryID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.refresh() } },
                        message: nil
                    )
                }
                ForEach(store.honorCategories) { honorCategory in
                    HonorCategoryRowView(honorCategory: honorCategory)
                        .tag(honorCategory.id)
                        .accessibilityIdentifier("honor-categories-row-\(honorCategory.id)")
                }
                Section {
                    HStack {
                        Button("Página anterior") {
                            Task { await store.loadPreviousPage() }
                        }
                        .disabled(!store.hasPreviousPage)
                        .accessibilityIdentifier("honor-categories-previous-page")
                        Spacer()
                        Text("Página \(store.page) de \(max(1, Int(ceil(Double(store.total) / Double(store.limit)))))")
                            .font(.footnote)
                            .foregroundStyle(Color.sacdiaTextSecondary)
                        Spacer()
                        Button("Página siguiente") {
                            Task { await store.loadNextPage() }
                        }
                        .disabled(!store.hasNextPage)
                        .accessibilityIdentifier("honor-categories-next-page")
                    }
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityElement(children: .contain)
                } header: {
                    Text("\(store.total) categorías")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("honor-categories-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
