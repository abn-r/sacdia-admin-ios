import SwiftUI

private enum ManagementModule: Hashable {
    case countries
    case unions
    case localFields
    case districts
    case churches
    case clubTypes
    case referenceCatalogs
}

private enum CountrySheet: Identifiable {
    case create
    case edit(Country)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(country):
            "edit-\(country.id)"
        }
    }
}

private enum UnionSheet: Identifiable {
    case create
    case edit(Union)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(union):
            "edit-\(union.id)"
        }
    }
}

private enum LocalFieldSheet: Identifiable {
    case create
    case edit(LocalField)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(localField):
            "edit-\(localField.id)"
        }
    }
}

private enum DistrictSheet: Identifiable {
    case create
    case edit(District)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(district):
            "edit-\(district.id)"
        }
    }
}

private enum ChurchSheet: Identifiable {
    case create
    case edit(Church)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(church):
            "edit-\(church.id)"
        }
    }
}

private enum ClubTypeSheet: Identifiable {
    case create
    case edit(ClubType)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(clubType):
            "edit-\(clubType.id)"
        }
    }
}

struct ManagementHomeView: View {
    let container: AppContainer
    @State private var moduleSelection: ManagementModule?
    @State private var countrySheet: CountrySheet?
    @State private var unionSheet: UnionSheet?
    @State private var localFieldSheet: LocalFieldSheet?
    @State private var districtSheet: DistrictSheet?
    @State private var churchSheet: ChurchSheet?
    @State private var clubTypeSheet: ClubTypeSheet?
    @State private var countriesStore: CountriesListStore
    @State private var unionsStore: UnionsListStore
    @State private var localFieldsStore: LocalFieldsListStore
    @State private var districtsStore: DistrictsListStore
    @State private var churchesStore: ChurchesListStore
    @State private var clubTypesStore: ClubTypesListStore

    init(container: AppContainer) {
        self.container = container
        let authorization = container.session.authorization
        _moduleSelection = State(
            initialValue: Self.initialModule(for: authorization)
        )
        _countriesStore = State(
            initialValue: CountriesListStore(
                repository: container.countriesRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
        _unionsStore = State(
            initialValue: UnionsListStore(
                repository: container.unionsRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
        _localFieldsStore = State(
            initialValue: LocalFieldsListStore(
                repository: container.localFieldsRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
        _districtsStore = State(
            initialValue: DistrictsListStore(
                repository: container.districtsRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
        _churchesStore = State(
            initialValue: ChurchesListStore(
                repository: container.churchesRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
        _clubTypesStore = State(
            initialValue: ClubTypesListStore(
                repository: container.clubTypesRepository,
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
        )
    }

    var body: some View {
        @Bindable var countriesStore = countriesStore
        @Bindable var unionsStore = unionsStore
        @Bindable var localFieldsStore = localFieldsStore
        @Bindable var districtsStore = districtsStore
        @Bindable var churchesStore = churchesStore
        @Bindable var clubTypesStore = clubTypesStore

        NavigationSplitView {
            List(selection: $moduleSelection) {
                if container.session.authorization.can(.countriesRead) {
                    moduleLabel(
                        title: "Países",
                        subtitle: "Catálogo territorial",
                        symbol: "globe.americas.fill",
                        color: Color.sacdiaGreen
                    )
                    .tag(ManagementModule.countries)
                    .accessibilityIdentifier("countries-module")
                }

                if container.session.authorization.can(.unionsRead) {
                    moduleLabel(
                        title: "Uniones",
                        subtitle: "Estructura institucional",
                        symbol: "point.3.connected.trianglepath.dotted",
                        color: Color.sacdiaYellow
                    )
                    .tag(ManagementModule.unions)
                    .accessibilityIdentifier("unions-module")
                }

                if container.session.authorization.can(.localFieldsRead) {
                    moduleLabel(
                        title: "Campos locales",
                        subtitle: "Organización territorial",
                        symbol: "map.fill",
                        color: Color.sacdiaCoral
                    )
                    .tag(ManagementModule.localFields)
                    .accessibilityIdentifier("local-fields-module")
                }

                if container.session.authorization.can(.districtsRead) {
                    moduleLabel(
                        title: "Distritos",
                        subtitle: "Cobertura eclesiástica",
                        symbol: "square.grid.2x2.fill",
                        color: Color.sacdiaNavy
                    )
                    .tag(ManagementModule.districts)
                    .accessibilityIdentifier("districts-module")
                }

                if container.session.authorization.can(.churchesRead) {
                    moduleLabel(
                        title: "Iglesias",
                        subtitle: "Comunidades locales",
                        symbol: "building.2.fill",
                        color: Color.sacdiaGreen
                    )
                    .tag(ManagementModule.churches)
                    .accessibilityIdentifier("churches-module")
                }

                if clubTypesStore.canRead {
                    moduleLabel(
                        title: "Tipos de club",
                        subtitle: "Catálogo de secciones",
                        symbol: "person.3.fill",
                        color: Color.sacdiaYellow
                    )
                    .tag(ManagementModule.clubTypes)
                    .accessibilityIdentifier("club-types-module")
                }

                if canAccessReferenceCatalogs {
                    moduleLabel(
                        title: "Catálogos administrativos",
                        subtitle: "Salud, actividades, finanzas y eventos",
                        symbol: "square.grid.2x2.fill",
                        color: Color.sacdiaCoral
                    )
                    .tag(ManagementModule.referenceCatalogs)
                    .accessibilityIdentifier("reference-catalogs-module")
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .navigationTitle("Gestión")
        } content: {
            switch moduleSelection {
            case .countries where countriesStore.canRead:
                CountriesListView(
                    store: countriesStore,
                    onCreate: { countrySheet = .create }
                )
            case .unions where unionsStore.canRead:
                UnionsListView(
                    store: unionsStore,
                    onCreate: { unionSheet = .create }
                )
            case .localFields where localFieldsStore.canRead:
                LocalFieldsListView(
                    store: localFieldsStore,
                    onCreate: { localFieldSheet = .create }
                )
            case .districts where districtsStore.canRead:
                DistrictsListView(
                    store: districtsStore,
                    onCreate: { districtSheet = .create }
                )
            case .churches where churchesStore.canRead:
                ChurchesListView(
                    store: churchesStore,
                    onCreate: { churchSheet = .create }
                )
            case .clubTypes where clubTypesStore.canRead:
                ClubTypesListView(
                    store: clubTypesStore,
                    onCreate: { clubTypeSheet = .create }
                )
            case .referenceCatalogs where canAccessReferenceCatalogs:
                ReferenceCatalogsHomeView(container: container)
            default:
                unavailableModule
            }
        } detail: {
            detail
        }
        .navigationSplitViewStyle(.balanced)
        .task(id: moduleSelection) {
            await loadSelectedModule()
        }
        .onChange(of: container.session.authorization) { _, authorization in
            countriesStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            unionsStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            localFieldsStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            districtsStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            churchesStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            clubTypesStore.synchronize(
                authorization: authorization,
                networkAvailability: container.session.networkAvailability
            )
            normalizeModuleSelection(for: authorization)
        }
        .onChange(of: container.session.networkAvailability) { _, availability in
            countriesStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
            unionsStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
            localFieldsStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
            districtsStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
            churchesStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
            clubTypesStore.synchronize(
                authorization: container.session.authorization,
                networkAvailability: availability
            )
        }
        .sheet(item: $countrySheet) { destination in
            switch destination {
            case .create:
                CountryFormView(
                    country: nil,
                    listStore: countriesStore,
                    onSaved: { await countriesStore.load() }
                )
            case let .edit(country):
                CountryFormView(
                    country: country,
                    listStore: countriesStore,
                    onSaved: { await countriesStore.load() }
                )
            }
        }
        .sheet(item: $unionSheet) { destination in
            switch destination {
            case .create:
                UnionFormView(
                    union: nil,
                    listStore: unionsStore,
                    onSaved: { await unionsStore.load() }
                )
            case let .edit(union):
                UnionFormView(
                    union: union,
                    listStore: unionsStore,
                    onSaved: { await unionsStore.load() }
                )
            }
        }
        .sheet(item: $localFieldSheet) { destination in
            switch destination {
            case .create:
                LocalFieldFormView(
                    localField: nil,
                    listStore: localFieldsStore,
                    onSaved: { await localFieldsStore.load() }
                )
            case let .edit(localField):
                LocalFieldFormView(
                    localField: localField,
                    listStore: localFieldsStore,
                    onSaved: { await localFieldsStore.load() }
                )
            }
        }
        .sheet(item: $districtSheet) { destination in
            switch destination {
            case .create:
                DistrictFormView(
                    district: nil,
                    listStore: districtsStore,
                    onSaved: { await districtsStore.load() }
                )
            case let .edit(district):
                DistrictFormView(
                    district: district,
                    listStore: districtsStore,
                    onSaved: { await districtsStore.load() }
                )
            }
        }
        .sheet(item: $churchSheet) { destination in
            switch destination {
            case .create:
                ChurchFormView(
                    church: nil,
                    listStore: churchesStore,
                    onSaved: { await churchesStore.load() }
                )
            case let .edit(church):
                ChurchFormView(
                    church: church,
                    listStore: churchesStore,
                    onSaved: { await churchesStore.load() }
                )
            }
        }
        .sheet(item: $clubTypeSheet) { destination in
            switch destination {
            case .create:
                ClubTypeFormView(
                    clubType: nil,
                    listStore: clubTypesStore,
                    onSaved: { await clubTypesStore.load() }
                )
            case let .edit(clubType):
                ClubTypeFormView(
                    clubType: clubType,
                    listStore: clubTypesStore,
                    onSaved: { await clubTypesStore.load() }
                )
            }
        }
        .tint(Color.sacdiaCoral)
    }

    private func moduleLabel(
        title: LocalizedStringKey,
        subtitle: LocalizedStringKey,
        symbol: String,
        color: Color
    ) -> some View {
        Label {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch moduleSelection {
        case .countries:
            if let country = countriesStore.countries.first(
                where: { $0.id == countriesStore.selectedCountryID }
            ) {
                CountryDetailView(
                    country: country,
                    canEdit: countriesStore.canUpdate,
                    canDeactivate: countriesStore.canDeactivate,
                    mutationState: countriesStore.mutationState,
                    onEdit: { countrySheet = .edit(country) },
                    onDeactivate: { await countriesStore.deactivate(country) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un país",
                    systemImage: "globe.americas",
                    description: Text("Selecciona un país de la lista para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .unions:
            if let union = unionsStore.unions.first(
                where: { $0.id == unionsStore.selectedUnionID }
            ) {
                UnionDetailView(
                    union: union,
                    countryName: unionsStore.countryName(for: union.countryID),
                    divisionName: unionsStore.divisionName(for: union.divisionID),
                    canEdit: unionsStore.canUpdate,
                    canDeactivate: unionsStore.canDeactivate,
                    mutationState: unionsStore.mutationState,
                    onEdit: { unionSheet = .edit(union) },
                    onDeactivate: { await unionsStore.deactivate(union) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona una unión",
                    systemImage: "point.3.connected.trianglepath.dotted",
                    description: Text("Selecciona una unión de la lista para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .localFields:
            if let localField = localFieldsStore.localFields.first(
                where: { $0.id == localFieldsStore.selectedLocalFieldID }
            ) {
                LocalFieldDetailView(
                    localField: localField,
                    unionName: localFieldsStore.unionName(
                        for: localField.unionID
                    ),
                    canEdit: localFieldsStore.canUpdate,
                    canDeactivate: localFieldsStore.canDeactivate,
                    mutationState: localFieldsStore.mutationState,
                    onEdit: { localFieldSheet = .edit(localField) },
                    onDeactivate: {
                        await localFieldsStore.deactivate(localField)
                    }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un campo local",
                    systemImage: "map",
                    description: Text(
                        "Selecciona un campo local de la lista para ver sus detalles."
                    )
                )
                .background(Color.sacdiaCanvas)
            }
        case .districts:
            if let district = districtsStore.districts.first(
                where: { $0.id == districtsStore.selectedDistrictID }
            ) {
                DistrictDetailView(
                    district: district,
                    localFieldName: districtsStore.localFieldName(
                        for: district.localFieldID
                    ),
                    canEdit: districtsStore.canUpdate,
                    canDeactivate: districtsStore.canDeactivate,
                    mutationState: districtsStore.mutationState,
                    onEdit: { districtSheet = .edit(district) },
                    onDeactivate: {
                        await districtsStore.deactivate(district)
                    }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un distrito",
                    systemImage: "square.grid.2x2",
                    description: Text(
                        "Selecciona un distrito de la lista para ver sus detalles."
                    )
                )
                .background(Color.sacdiaCanvas)
            }
        case .churches:
            if let church = churchesStore.churches.first(
                where: { $0.id == churchesStore.selectedChurchID }
            ) {
                ChurchDetailView(
                    church: church,
                    districtName: churchesStore.districtName(
                        for: church.districtID
                    ),
                    canEdit: churchesStore.canUpdate,
                    canDeactivate: churchesStore.canDeactivate,
                    mutationState: churchesStore.mutationState,
                    onEdit: { churchSheet = .edit(church) },
                    onDeactivate: {
                        await churchesStore.deactivate(church)
                    }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona una iglesia",
                    systemImage: "building.2",
                    description: Text(
                        "Selecciona una iglesia de la lista para ver sus detalles."
                    )
                )
                .background(Color.sacdiaCanvas)
            }
        case .clubTypes:
            if let clubType = clubTypesStore.clubTypes.first(
                where: { $0.id == clubTypesStore.selectedClubTypeID }
            ) {
                ClubTypeDetailView(
                    clubType: clubType,
                    canEdit: clubTypesStore.canUpdate,
                    canDeactivate: clubTypesStore.canDeactivate,
                    mutationState: clubTypesStore.mutationState,
                    onEdit: { clubTypeSheet = .edit(clubType) },
                    onDeactivate: {
                        await clubTypesStore.deactivate(clubType)
                    }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un tipo de club",
                    systemImage: "person.3",
                    description: Text(
                        "Selecciona un tipo de club de la lista para ver sus detalles."
                    )
                )
                .background(Color.sacdiaCanvas)
            }
        case .referenceCatalogs:
            ContentUnavailableView(
                "Selecciona un catálogo",
                systemImage: "square.grid.2x2",
                description: Text("Selecciona un catálogo administrativo en la columna central.")
            )
            .background(Color.sacdiaCanvas)
        case nil:
            unavailableModule
        }
    }

    private var unavailableModule: some View {
        ContentUnavailableView(
            "Sin módulos disponibles",
            systemImage: "lock",
            description: Text("Tu cuenta no tiene permisos para administrar catálogos.")
        )
        .background(Color.sacdiaCanvas)
    }

    private func loadSelectedModule() async {
        switch moduleSelection {
        case .countries:
            guard case .idle = countriesStore.state else { return }
            await countriesStore.load()
        case .unions:
            guard case .idle = unionsStore.state else { return }
            await unionsStore.load()
        case .localFields:
            guard case .idle = localFieldsStore.state else { return }
            await localFieldsStore.load()
        case .districts:
            guard case .idle = districtsStore.state else { return }
            await districtsStore.load()
        case .churches:
            guard case .idle = churchesStore.state else { return }
            await churchesStore.load()
        case .clubTypes:
            guard case .idle = clubTypesStore.state else { return }
            await clubTypesStore.load()
        case .referenceCatalogs:
            return
        case nil:
            return
        }
    }

    private func normalizeModuleSelection(for authorization: AuthorizationContext) {
        switch moduleSelection {
        case .countries where authorization.can(.countriesRead):
            return
        case .unions where authorization.can(.unionsRead):
            return
        case .localFields where authorization.can(.localFieldsRead):
            return
        case .districts where authorization.can(.districtsRead):
            return
        case .churches where authorization.can(.churchesRead):
            return
        case .clubTypes where clubTypesStore.canRead:
            return
        case .referenceCatalogs where canAccessReferenceCatalogs:
            return
        default:
            moduleSelection = Self.initialModule(for: authorization)
        }
    }

    private static func initialModule(
        for authorization: AuthorizationContext
    ) -> ManagementModule? {
        if authorization.can(.countriesRead) {
            return .countries
        }
        if authorization.can(.unionsRead) {
            return .unions
        }
        if authorization.can(.localFieldsRead) {
            return .localFields
        }
        if authorization.can(.districtsRead) {
            return .districts
        }
        if authorization.can(.churchesRead) {
            return .churches
        }
        if authorization.isGlobalAdmin, authorization.can(.catalogsRead) {
            return .clubTypes
        }
        if authorization.isGlobalAdmin,
           authorization.can(.camporeeEventTypesRead)
            || authorization.can(.honorCategoriesRead) {
            return .referenceCatalogs
        }
        return nil
    }

    private var canAccessReferenceCatalogs: Bool {
        let authorization = container.session.authorization
        return authorization.isGlobalAdmin
            && (authorization.can(.catalogsRead)
                || authorization.can(.camporeeEventTypesRead)
                || authorization.can(.honorCategoriesRead))
    }
}
