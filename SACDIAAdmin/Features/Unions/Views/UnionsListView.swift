import SwiftUI

struct UnionsListView: View {
    @Bindable var store: UnionsListStore
    let onCreate: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if store.canLoadLookups {
                filters
            }
            content
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Uniones")
        .searchable(text: $store.query.text, prompt: "Buscar por nombre o abreviatura")
        .accessibilityIdentifier("unions-screen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agregar unión", systemImage: "plus", action: onCreate)
                    .disabled(!store.canCreate)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("unions-add")
            }
        }
    }

    private var filters: some View {
        SacdiaSurface {
            HStack(spacing: DesignTokens.Spacing.large) {
                Picker("País", selection: countryFilter) {
                    Text("Todos los países").tag(Int?.none)
                    ForEach(store.countries) { country in
                        Text(optionLabel(country.name, isActive: country.isActive))
                            .tag(Int?.some(country.id))
                    }
                }
                .accessibilityIdentifier("unions-country-filter")

                Picker("División", selection: divisionFilter) {
                    Text("Todas las divisiones").tag(Int?.none)
                    ForEach(store.divisions) { division in
                        Text(optionLabel(division.name, isActive: division.isActive))
                            .tag(Int?.some(division.id))
                    }
                }
                .accessibilityIdentifier("unions-division-filter")
            }
            .pickerStyle(.menu)
        }
        .padding(.horizontal, DesignTokens.screenMargin)
        .padding(.vertical, DesignTokens.Spacing.small)
    }

    @ViewBuilder
    private var content: some View {
        switch store.state {
        case .idle, .loading(previous: nil):
            OperationLoadingView(title: "Cargando uniones…")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .empty:
            OperationEmptyView(
                title: "No hay uniones",
                message: hasActiveFilters
                    ? "No hay uniones para los filtros seleccionados."
                    : "No hay uniones disponibles para mostrar.",
                actionTitle: !hasActiveFilters && store.canCreate ? "Agregar unión" : nil,
                action: !hasActiveFilters && store.canCreate ? onCreate : nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .failed(_, previous: nil) where store.networkAvailability == .offline:
            OperationOfflineView(
                title: "Sin conexión",
                message: "Conéctate a internet para cargar las uniones."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        case let .failed(error, previous: nil):
            OperationErrorView(
                title: "No fue posible cargar las uniones",
                error: error,
                retry: { Task { await store.load() } }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        default:
            List(selection: $store.selectedUnionID) {
                if let lookupError = store.lookupError {
                    OperationInlineErrorView(
                        error: lookupError,
                        retry: { Task { await store.load() } },
                        message: String(localized: "No fue posible cargar países y divisiones.")
                    )
                }
                if case let .failed(error, previous: .some(_)) = store.state {
                    OperationInlineErrorView(
                        error: error,
                        retry: { Task { await store.load() } },
                        message: nil
                    )
                }
                ForEach(store.filteredUnions) { union in
                    UnionRowView(
                        union: union,
                        countryName: store.countryName(for: union.countryID),
                        divisionName: store.divisionName(for: union.divisionID)
                    )
                    .tag(union.id)
                    .accessibilityIdentifier("unions-row-\(union.id)")
                }
                if !store.unions.isEmpty, store.filteredUnions.isEmpty {
                    ContentUnavailableView(
                        "Sin resultados",
                        systemImage: "magnifyingglass",
                        description: Text("Prueba con otro nombre o abreviatura.")
                    )
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .accessibilityIdentifier("unions-list")
            .overlay(alignment: .top) {
                if case .loading(previous: .some) = store.state {
                    ProgressView()
                        .padding(DesignTokens.Spacing.small)
                }
            }
        }
    }

    private var countryFilter: Binding<Int?> {
        Binding(
            get: { store.filters.countryID },
            set: { value in Task { await store.setCountryFilter(value) } }
        )
    }

    private var divisionFilter: Binding<Int?> {
        Binding(
            get: { store.filters.divisionID },
            set: { value in Task { await store.setDivisionFilter(value) } }
        )
    }

    private var hasActiveFilters: Bool {
        store.filters.countryID != nil || store.filters.divisionID != nil
    }

    private func optionLabel(_ name: String, isActive: Bool) -> String {
        isActive ? name : String(localized: "\(name) (inactivo)")
    }
}
