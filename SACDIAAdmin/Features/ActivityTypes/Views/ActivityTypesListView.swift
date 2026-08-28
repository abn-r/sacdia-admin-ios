import SwiftUI

struct ActivityTypesListView: View {
    @Bindable var store: ActivityTypesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Tipos de actividad")
            .searchable(text: $store.query.text, prompt: "Buscar por código, nombre o descripción")
            .accessibilityIdentifier("activityTypes-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar tipo de actividad", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("activityTypes-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando tipos de actividad…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay tipos de actividad",
                message: "No hay tipos de actividad disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar tipo de actividad" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los tipos de actividad."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los tipos de actividad",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedActivityTypeID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredActivityTypes) { activityType in
                    ActivityTypeRowView(activityType: activityType)
                        .tag(activityType.id)
                        .accessibilityIdentifier("activityTypes-row-\(activityType.id)")
                }
                if !store.activityTypes.isEmpty, store.filteredActivityTypes.isEmpty {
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
            .accessibilityIdentifier("activityTypes-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
