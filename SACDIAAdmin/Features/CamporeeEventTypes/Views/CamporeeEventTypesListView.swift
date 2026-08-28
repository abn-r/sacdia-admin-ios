import SwiftUI

struct CamporeeEventTypesListView: View {
    @Bindable var store: CamporeeEventTypesListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Tipos de evento de camporee")
            .searchable(text: $store.query.text, prompt: "Buscar por código, nombre o descripción")
            .accessibilityIdentifier("camporeeEventTypes-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar tipo de evento de camporee", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("camporeeEventTypes-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando tipos de evento de camporee…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay tipos de evento de camporee",
                message: "No hay tipos de evento de camporee disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar tipo de evento de camporee" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los tipos de evento de camporee."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los tipos de evento de camporee",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedCamporeeEventTypeID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredCamporeeEventTypes) { camporeeEventType in
                    CamporeeEventTypeRowView(camporeeEventType: camporeeEventType)
                        .tag(camporeeEventType.id)
                        .accessibilityIdentifier("camporeeEventTypes-row-\(camporeeEventType.id)")
                }
                if !store.camporeeEventTypes.isEmpty, store.filteredCamporeeEventTypes.isEmpty {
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
            .accessibilityIdentifier("camporeeEventTypes-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
