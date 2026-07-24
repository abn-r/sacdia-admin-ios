import SwiftUI

private enum ManagementModule: Hashable { case countries }
private enum CountrySheet: Identifiable { case create; case edit(Country); var id: String { switch self { case .create: "create"; case let .edit(country): "edit-\(country.id)" } } }

struct ManagementHomeView: View {
    let container: AppContainer
    @State private var moduleSelection: ManagementModule? = .countries
    @State private var sheet: CountrySheet?
    @State private var countriesStore: CountriesListStore

    init(container: AppContainer) {
        self.container = container
        _countriesStore = State(initialValue: CountriesListStore(repository: container.countriesRepository, authorization: container.session.authorization, networkAvailability: container.session.networkAvailability))
    }

    var body: some View {
        @Bindable var countriesStore = countriesStore
        NavigationSplitView {
            List(selection: $moduleSelection) {
                if container.session.authorization.can(.countriesRead) { Label("Países", systemImage: "globe.americas").tag(ManagementModule.countries).accessibilityIdentifier("countries-module") }
            }.navigationTitle("Gestión")
        } content: {
            if moduleSelection == .countries, countriesStore.canRead {
                CountriesListView(store: countriesStore, onCreate: { sheet = .create })
            } else { ContentUnavailableView("Sin módulos disponibles", systemImage: "lock", description: Text("Tu cuenta no tiene permisos para administrar catálogos.")) }
        } detail: {
            if let country = countriesStore.countries.first(where: { $0.id == countriesStore.selectedCountryID }) {
                CountryDetailView(country: country, canEdit: countriesStore.canUpdate, canDeactivate: countriesStore.canDeactivate, mutationState: countriesStore.mutationState, onEdit: { sheet = .edit(country) }, onDeactivate: { await countriesStore.deactivate(country) })
            } else { ContentUnavailableView("Selecciona un país", systemImage: "globe.americas", description: Text("Selecciona un país de la lista para ver sus detalles.")) }
        }
        .task { await countriesStore.load() }
        .onChange(of: container.session.authorization) { _, value in
            countriesStore.synchronize(authorization: value, networkAvailability: container.session.networkAvailability)
            if !value.can(.countriesRead) { moduleSelection = nil }
        }
        .onChange(of: container.session.networkAvailability) { _, value in countriesStore.synchronize(authorization: container.session.authorization, networkAvailability: value) }
        .sheet(item: $sheet) { destination in
            switch destination {
            case .create: CountryFormView(country: nil, listStore: countriesStore, onSaved: { await countriesStore.load() })
            case let .edit(country): CountryFormView(country: country, listStore: countriesStore, onSaved: { await countriesStore.load() })
            }
        }
    }
}
