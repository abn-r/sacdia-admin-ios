import SwiftUI

struct CountriesListView: View {
    @Bindable var store: CountriesListStore
    let onCreate: () -> Void

    var body: some View {
        Group {
            switch store.state {
            case .idle, .loading(previous: nil):
                OperationLoadingView(title: "Cargando países…")
            case .empty:
                if store.canCreate {
                    OperationEmptyView(title: "No hay países", message: "Agrega el primer país cuando estés listo.", actionTitle: "Agregar país", action: onCreate)
                } else {
                    OperationEmptyView(title: "No hay países", message: "No hay países disponibles para mostrar.", actionTitle: nil, action: nil)
                }
            case .failed(_, previous: nil) where store.networkAvailability == .offline:
                OperationOfflineView(title: "Sin conexión", message: "Conéctate a internet para cargar países.")
            case let .failed(error, previous: nil):
                OperationErrorView(title: "No fue posible cargar los países", error: error, retry: { Task { await store.load() } })
            default:
                List(selection: $store.selectedCountryID) {
                    if store.networkAvailability == .offline {
                        OfflineBanner()
                        if store.isShowingCachedData {
                            Text("Mostrando datos guardados, solo lectura.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("countries-offline-cached")
                        }
                    } else if store.isShowingCachedData {
                        Text("Mostrando datos guardados mientras se actualiza.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    if case let .failed(error, previous: .some(_)) = store.state {
                        OperationInlineErrorView(error: error, retry: { Task { await store.load() } }, message: nil)
                    }
                    ForEach(store.filteredCountries) { country in
                        HStack {
                            VStack(alignment: .leading) { Text(country.name); Text(country.abbreviation).font(.caption).foregroundStyle(.secondary) }
                            Spacer(); StatusBadge(isActive: country.isActive)
                        }
                        .tag(country.id)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("countries-row-\(country.id)")
                    }
                    if !store.countries.isEmpty, store.filteredCountries.isEmpty {
                        ContentUnavailableView("Sin resultados", systemImage: "magnifyingglass", description: Text("Prueba con otro nombre o abreviatura."))
                    }
                }
                .accessibilityIdentifier("countries-list")
            }
        }
        .navigationTitle("Países")
        .searchable(text: $store.query.text, prompt: "Buscar por nombre o abreviatura")
        .accessibilityIdentifier("countries-screen")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Agregar país", systemImage: "plus", action: onCreate)
                    .disabled(!store.canCreate)
                    .frame(minHeight: DesignTokens.controlMinimumHeight)
                    .accessibilityIdentifier("countries-add")
            }
        }
    }
}

#Preview("Países guardados sin conexión") {
    NavigationStack {
        CountriesListView(store: CountriesPreviewFixtures.offlineCachedStore, onCreate: {})
    }
}

@MainActor
private enum CountriesPreviewFixtures {
    static let offlineCachedStore: CountriesListStore = {
        let store = CountriesListStore(
            repository: UnavailableCountriesRepository(),
            authorization: AuthorizationContext(permissions: [.countriesRead]),
            networkAvailability: .offline
        )
        store.state = .loaded([
            Country(id: 1, name: "México", abbreviation: "MX", isActive: true),
            Country(id: 2, name: "Canadá", abbreviation: "CA", isActive: true)
        ])
        store.isShowingCachedData = true
        return store
    }()
}
