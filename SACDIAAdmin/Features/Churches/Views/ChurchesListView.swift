import SwiftUI

struct ChurchesListView: View {
    @Bindable var store: ChurchesListStore
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if store.canLoadLookups {
                filters
            }
            content
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Iglesias")
        .searchable(text: $store.query.text, prompt: "Buscar por nombre")
        .accessibilityIdentifier("churches-screen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agregar iglesia", systemImage: "plus", action: onCreate)
                    .disabled(!store.canCreate)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("churches-add")
            }
        }
    }

    private var filters: some View {
        SacdiaSurface {
            Picker("Distrito", selection: districtFilter) {
                Text("Todos los distritos").tag(Int?.none)
                ForEach(store.districts) { district in
                    Text(
                        optionLabel(
                            district.name,
                            isActive: district.isActive
                        )
                    )
                    .tag(Int?.some(district.id))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("churches-district-filter")
        }
        .padding(.horizontal, DesignTokens.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.small)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando iglesias…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay iglesias",
                message: store.filters.districtID == nil
                    ? "No hay iglesias disponibles para mostrar."
                    : "No hay iglesias para el distrito seleccionado.",
                actionTitle: store.filters.districtID == nil && store.canCreate
                    ? "Agregar iglesia"
                    : nil,
                action: store.filters.districtID == nil && store.canCreate
                    ? onCreate
                    : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar las iglesias."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar las iglesias",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedChurchID) {
                if let lookupError = store.lookupError {
                    OperationInlineErrorView(
                        error: lookupError,
                        retry: { Task { await store.load() } },
                        message: String(
                            localized: "No fue posible cargar los distritos."
                        )
                    )
                }
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredChurches) { church in
                    ChurchRowView(
                        church: church,
                        districtName: store.districtName(
                            for: church.districtID
                        )
                    )
                    .tag(church.id)
                    .accessibilityIdentifier("churches-row-\(church.id)")
                }
                if !store.churches.isEmpty, store.filteredChurches.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("churches-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }

    private var districtFilter: Binding<Int?> {
        Binding(
            get: { store.filters.districtID },
            set: { value in
                Task { await store.setDistrictFilter(value) }
            }
        )
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
