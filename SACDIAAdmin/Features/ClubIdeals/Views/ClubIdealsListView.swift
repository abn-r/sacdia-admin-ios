import SwiftUI

struct ClubIdealsListView: View {
    @Bindable var store: ClubIdealsListStore
    let onCreate: () -> Void

    var body: some View {
        content
            .background(Color.sacdiaCanvas)
            .navigationTitle("Ideales de club")
            .searchable(text: $store.query.text, prompt: "Buscar por nombre o ideal")
            .accessibilityIdentifier("club-ideals-screen")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Agregar ideal de club", systemImage: "plus", action: onCreate)
                        .disabled(!store.canCreate)
                        .frame(minHeight: DesignTokens.controlMinimumHeight)
                        .accessibilityIdentifier("club-ideals-add")
                }
            }
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando ideales de club…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay ideales de club",
                message: "No hay ideales de club disponibles para mostrar.",
                actionTitle: store.canCreate ? "Agregar ideal de club" : nil,
                action: store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los ideales de club."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los ideales de club",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedClubIdealID) {
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredClubIdeals) { clubIdeal in
                    ClubIdealRowView(clubIdeal: clubIdeal)
                        .tag(clubIdeal.id)
                        .accessibilityIdentifier("club-ideals-row-\(clubIdeal.id)")
                }
                if !store.clubIdeals.isEmpty, store.filteredClubIdeals.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre o ideal.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("club-ideals-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }
}
