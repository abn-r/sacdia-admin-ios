import SwiftUI

struct DistrictsListView: View {
    @Bindable var store: DistrictsListStore
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if store.canLoadLookups {
                filters
            }
            content
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Distritos")
        .searchable(text: $store.query.text, prompt: "Buscar por nombre")
        .accessibilityIdentifier("districts-screen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agregar distrito", systemImage: "plus", action: onCreate)
                    .disabled(!store.canCreate)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("districts-add")
            }
        }
    }

    private var filters: some View {
        SacdiaSurface {
            Picker("Campo local", selection: localFieldFilter) {
                Text("Todos los campos locales").tag(Int?.none)
                ForEach(store.localFields) { localField in
                    Text(
                        optionLabel(
                            localField.name,
                            isActive: localField.isActive
                        )
                    )
                    .tag(Int?.some(localField.id))
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("districts-local-field-filter")
        }
        .padding(.horizontal, DesignTokens.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.small)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando distritos…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay distritos",
                message: store.filters.localFieldID == nil
                    ? "No hay distritos disponibles para mostrar."
                    : "No hay distritos para el campo local seleccionado.",
                actionTitle: store.filters.localFieldID == nil && store.canCreate
                    ? "Agregar distrito"
                    : nil,
                action: store.filters.localFieldID == nil && store.canCreate
                    ? onCreate
                    : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar los distritos."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar los distritos",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedDistrictID) {
                if let lookupError = store.lookupError {
                    OperationInlineErrorView(
                        error: lookupError,
                        retry: { Task { await store.load() } },
                        message: String(
                            localized: "No fue posible cargar los campos locales."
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
                ForEach(store.filteredDistricts) { district in
                    DistrictRowView(
                        district: district,
                        localFieldName: store.localFieldName(
                            for: district.localFieldID
                        )
                    )
                    .tag(district.id)
                    .accessibilityIdentifier("districts-row-\(district.id)")
                }
                if !store.districts.isEmpty, store.filteredDistricts.isEmpty {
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
            .accessibilityIdentifier("districts-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }

    private var localFieldFilter: Binding<Int?> {
        Binding(
            get: { store.filters.localFieldID },
            set: { value in
                Task { await store.setLocalFieldFilter(value) }
            }
        )
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
