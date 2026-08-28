import SwiftUI

private enum ReferenceCatalogModule: Hashable {
    case clubIdeals
    case relationshipTypes
    case allergies
    case diseases
    case medicines
    case activityTypes
    case financeCategories
    case inventoryCategories
    case camporeeEventTypes
    case honorCategories
}

private enum ClubIdealSheet: Identifiable {
    case create
    case edit(ClubIdeal)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(clubIdeal):
            "edit-\(clubIdeal.id)"
        }
    }
}

private enum RelationshipTypeSheet: Identifiable {
    case create
    case edit(RelationshipType)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(relationshipType):
            "edit-\(relationshipType.id)"
        }
    }
}

private enum AllergySheet: Identifiable {
    case create
    case edit(Allergy)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(allergy):
            "edit-\(allergy.id)"
        }
    }
}

private enum DiseaseSheet: Identifiable {
    case create
    case edit(Disease)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(disease):
            "edit-\(disease.id)"
        }
    }
}

private enum MedicineSheet: Identifiable {
    case create
    case edit(Medicine)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(medicine):
            "edit-\(medicine.id)"
        }
    }
}

private enum ActivityTypeSheet: Identifiable {
    case create
    case edit(ActivityType)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(activityType):
            "edit-\(activityType.id)"
        }
    }
}

private enum FinanceCategorySheet: Identifiable {
    case create
    case edit(FinanceCategory)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(financeCategory):
            "edit-\(financeCategory.id)"
        }
    }
}

private enum InventoryCategorySheet: Identifiable {
    case create
    case edit(InventoryCategory)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(inventoryCategory):
            "edit-\(inventoryCategory.id)"
        }
    }
}

private enum CamporeeEventTypeSheet: Identifiable {
    case create
    case edit(CamporeeEventType)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(camporeeEventType):
            "edit-\(camporeeEventType.id)"
        }
    }
}

private enum HonorCategorySheet: Identifiable {
    case create
    case edit(HonorCategory)

    var id: String {
        switch self {
        case .create:
            "create"
        case let .edit(honorCategory):
            "edit-\(honorCategory.id)"
        }
    }
}

struct ReferenceCatalogsHomeView: View {
    let container: AppContainer
    @State private var selection: ReferenceCatalogModule?
    @State private var clubIdealSheet: ClubIdealSheet?
    @State private var relationshipTypeSheet: RelationshipTypeSheet?
    @State private var allergySheet: AllergySheet?
    @State private var diseaseSheet: DiseaseSheet?
    @State private var medicineSheet: MedicineSheet?
    @State private var activityTypeSheet: ActivityTypeSheet?
    @State private var financeCategorySheet: FinanceCategorySheet?
    @State private var inventoryCategorySheet: InventoryCategorySheet?
    @State private var camporeeEventTypeSheet: CamporeeEventTypeSheet?
    @State private var honorCategorySheet: HonorCategorySheet?
    @State private var clubTypesStore: ClubTypesListStore
    @State private var clubIdealsStore: ClubIdealsListStore
    @State private var relationshipTypesStore: RelationshipTypesListStore
    @State private var allergiesStore: AllergiesListStore
    @State private var diseasesStore: DiseasesListStore
    @State private var medicinesStore: MedicinesListStore
    @State private var activityTypesStore: ActivityTypesListStore
    @State private var financeCategoriesStore: FinanceCategoriesListStore
    @State private var inventoryCategoriesStore: InventoryCategoriesListStore
    @State private var camporeeEventTypesStore: CamporeeEventTypesListStore
    @State private var honorCategoriesStore: HonorCategoriesListStore

    init(container: AppContainer) {
        self.container = container
        let authorization = container.session.authorization
        _selection = State(initialValue: Self.initialSelection(for: authorization))
        _clubTypesStore = State(initialValue: ClubTypesListStore(
            repository: container.clubTypesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _clubIdealsStore = State(initialValue: ClubIdealsListStore(
            repository: container.clubIdealsRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _relationshipTypesStore = State(initialValue: RelationshipTypesListStore(
            repository: container.relationshipTypesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _allergiesStore = State(initialValue: AllergiesListStore(
            repository: container.allergiesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _diseasesStore = State(initialValue: DiseasesListStore(
            repository: container.diseasesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _medicinesStore = State(initialValue: MedicinesListStore(
            repository: container.medicinesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _activityTypesStore = State(initialValue: ActivityTypesListStore(
            repository: container.activityTypesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _financeCategoriesStore = State(initialValue: FinanceCategoriesListStore(
            repository: container.financeCategoriesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _inventoryCategoriesStore = State(initialValue: InventoryCategoriesListStore(
            repository: container.inventoryCategoriesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _camporeeEventTypesStore = State(initialValue: CamporeeEventTypesListStore(
            repository: container.camporeeEventTypesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
        _honorCategoriesStore = State(initialValue: HonorCategoriesListStore(
            repository: container.honorCategoriesRepository,
            authorization: authorization,
            networkAvailability: container.session.networkAvailability
        ))
    }

    var body: some View {
        @Bindable var clubIdealsStore = clubIdealsStore
        @Bindable var relationshipTypesStore = relationshipTypesStore
        @Bindable var allergiesStore = allergiesStore
        @Bindable var diseasesStore = diseasesStore
        @Bindable var medicinesStore = medicinesStore
        @Bindable var activityTypesStore = activityTypesStore
        @Bindable var financeCategoriesStore = financeCategoriesStore
        @Bindable var inventoryCategoriesStore = inventoryCategoriesStore
        @Bindable var camporeeEventTypesStore = camporeeEventTypesStore
        @Bindable var honorCategoriesStore = honorCategoriesStore

        NavigationSplitView {
            List(selection: $selection) {
                if clubIdealsStore.canRead {
                    moduleLabel(title: "Ideales de club", symbol: "text.quote", color: Color.sacdiaYellow)
                        .tag(ReferenceCatalogModule.clubIdeals)
                        .accessibilityIdentifier("club-ideals-module")
                }
                if relationshipTypesStore.canRead {
                    moduleLabel(title: "Tipos de relación", symbol: "person.2", color: Color.sacdiaCoral)
                        .tag(ReferenceCatalogModule.relationshipTypes)
                        .accessibilityIdentifier("relationship-types-module")
                }
                if allergiesStore.canRead {
                    moduleLabel(title: "Alergias", symbol: "allergens", color: Color.sacdiaGreen)
                        .tag(ReferenceCatalogModule.allergies)
                        .accessibilityIdentifier("allergies-module")
                }
                if diseasesStore.canRead {
                    moduleLabel(title: "Enfermedades", symbol: "cross.case", color: Color.sacdiaCoral)
                        .tag(ReferenceCatalogModule.diseases)
                        .accessibilityIdentifier("diseases-module")
                }
                if medicinesStore.canRead {
                    moduleLabel(title: "Medicamentos", symbol: "pills", color: Color.sacdiaNavy)
                        .tag(ReferenceCatalogModule.medicines)
                        .accessibilityIdentifier("medicines-module")
                }
                if activityTypesStore.canRead {
                    moduleLabel(title: "Tipos de actividad", symbol: "figure.run", color: Color.sacdiaGreen)
                        .tag(ReferenceCatalogModule.activityTypes)
                        .accessibilityIdentifier("activity-types-module")
                }
                if financeCategoriesStore.canRead {
                    moduleLabel(title: "Categorías financieras", symbol: "banknote", color: Color.sacdiaYellow)
                        .tag(ReferenceCatalogModule.financeCategories)
                        .accessibilityIdentifier("finance-categories-module")
                }
                if inventoryCategoriesStore.canRead {
                    moduleLabel(title: "Categorías de inventario", symbol: "shippingbox", color: Color.sacdiaNavy)
                        .tag(ReferenceCatalogModule.inventoryCategories)
                        .accessibilityIdentifier("inventory-categories-module")
                }
                if camporeeEventTypesStore.canRead {
                    moduleLabel(title: "Eventos de camporee", symbol: "tent", color: Color.sacdiaCoral)
                        .tag(ReferenceCatalogModule.camporeeEventTypes)
                        .accessibilityIdentifier("camporee-event-types-module")
                }
                if honorCategoriesStore.canRead {
                    moduleLabel(title: "Categorías de honores", symbol: "medal", color: Color.sacdiaYellow)
                        .tag(ReferenceCatalogModule.honorCategories)
                        .accessibilityIdentifier("honor-categories-module")
                }
            }
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(Color.sacdiaCanvas)
            .navigationTitle("Catálogos")
        } content: {
            catalogList
        } detail: {
            catalogDetail
        }
        .navigationSplitViewStyle(.balanced)
        .task(id: selection) {
            await loadSelectedCatalog()
        }
        .onChange(of: container.session.authorization) { _, authorization in
            synchronizeStores(authorization: authorization, networkAvailability: container.session.networkAvailability)
            normalizeSelection(for: authorization)
        }
        .onChange(of: container.session.networkAvailability) { _, availability in
            synchronizeStores(authorization: container.session.authorization, networkAvailability: availability)
        }
        .sheet(item: $clubIdealSheet) { destination in
            switch destination {
            case .create:
                ClubIdealFormView(
                    clubIdeal: nil,
                    listStore: clubIdealsStore,
                    clubTypeOptions: clubTypesStore.clubTypes.map { ClubIdealClubTypeOption(clubType: $0) },
                    onRetryClubTypes: { await reloadClubTypes() },
                    onSaved: { await clubIdealsStore.load() }
                )
            case let .edit(clubIdeal):
                ClubIdealFormView(
                    clubIdeal: clubIdeal,
                    listStore: clubIdealsStore,
                    clubTypeOptions: clubTypesStore.clubTypes.map { ClubIdealClubTypeOption(clubType: $0) },
                    onRetryClubTypes: { await reloadClubTypes() },
                    onSaved: { await clubIdealsStore.load() }
                )
            }
        }
        .sheet(item: $relationshipTypeSheet) { destination in
            switch destination {
            case .create:
                RelationshipTypeFormView(
                    relationshipType: nil,
                    listStore: relationshipTypesStore,
                    onSaved: { await relationshipTypesStore.load() }
                )
            case let .edit(relationshipType):
                RelationshipTypeFormView(
                    relationshipType: relationshipType,
                    listStore: relationshipTypesStore,
                    onSaved: { await relationshipTypesStore.load() }
                )
            }
        }
        .sheet(item: $allergySheet) { destination in
            switch destination {
            case .create:
                AllergyFormView(
                    allergy: nil,
                    listStore: allergiesStore,
                    onSaved: { await allergiesStore.load() }
                )
            case let .edit(allergy):
                AllergyFormView(
                    allergy: allergy,
                    listStore: allergiesStore,
                    onSaved: { await allergiesStore.load() }
                )
            }
        }
        .sheet(item: $diseaseSheet) { destination in
            switch destination {
            case .create:
                DiseaseFormView(
                    disease: nil,
                    listStore: diseasesStore,
                    onSaved: { await diseasesStore.load() }
                )
            case let .edit(disease):
                DiseaseFormView(
                    disease: disease,
                    listStore: diseasesStore,
                    onSaved: { await diseasesStore.load() }
                )
            }
        }
        .sheet(item: $medicineSheet) { destination in
            switch destination {
            case .create:
                MedicineFormView(
                    medicine: nil,
                    listStore: medicinesStore,
                    onSaved: { await medicinesStore.load() }
                )
            case let .edit(medicine):
                MedicineFormView(
                    medicine: medicine,
                    listStore: medicinesStore,
                    onSaved: { await medicinesStore.load() }
                )
            }
        }
        .sheet(item: $activityTypeSheet) { destination in
            switch destination {
            case .create:
                ActivityTypeFormView(
                    activityType: nil,
                    listStore: activityTypesStore,
                    onSaved: { await activityTypesStore.load() }
                )
            case let .edit(activityType):
                ActivityTypeFormView(
                    activityType: activityType,
                    listStore: activityTypesStore,
                    onSaved: { await activityTypesStore.load() }
                )
            }
        }
        .sheet(item: $financeCategorySheet) { destination in
            switch destination {
            case .create:
                FinanceCategoryFormView(
                    financeCategory: nil,
                    listStore: financeCategoriesStore,
                    onSaved: { await financeCategoriesStore.load() }
                )
            case let .edit(financeCategory):
                FinanceCategoryFormView(
                    financeCategory: financeCategory,
                    listStore: financeCategoriesStore,
                    onSaved: { await financeCategoriesStore.load() }
                )
            }
        }
        .sheet(item: $inventoryCategorySheet) { destination in
            switch destination {
            case .create:
                InventoryCategoryFormView(
                    inventoryCategory: nil,
                    listStore: inventoryCategoriesStore,
                    onSaved: { await inventoryCategoriesStore.load() }
                )
            case let .edit(inventoryCategory):
                InventoryCategoryFormView(
                    inventoryCategory: inventoryCategory,
                    listStore: inventoryCategoriesStore,
                    onSaved: { await inventoryCategoriesStore.load() }
                )
            }
        }
        .sheet(item: $camporeeEventTypeSheet) { destination in
            switch destination {
            case .create:
                CamporeeEventTypeFormView(
                    camporeeEventType: nil,
                    listStore: camporeeEventTypesStore,
                    onSaved: { await camporeeEventTypesStore.load() }
                )
            case let .edit(camporeeEventType):
                CamporeeEventTypeFormView(
                    camporeeEventType: camporeeEventType,
                    listStore: camporeeEventTypesStore,
                    onSaved: { await camporeeEventTypesStore.load() }
                )
            }
        }
        .sheet(item: $honorCategorySheet) { destination in
            switch destination {
            case .create:
                HonorCategoryFormView(
                    honorCategory: nil,
                    listStore: honorCategoriesStore,
                    onSaved: { await honorCategoriesStore.refresh() }
                )
            case let .edit(honorCategory):
                HonorCategoryFormView(
                    honorCategory: honorCategory,
                    listStore: honorCategoriesStore,
                    onSaved: { await honorCategoriesStore.refresh() }
                )
            }
        }
        .tint(Color.sacdiaCoral)
    }

    @ViewBuilder
    private var catalogList: some View {
        switch selection {
        case .clubIdeals where clubIdealsStore.canRead:
            ClubIdealsListView(store: clubIdealsStore, onCreate: { clubIdealSheet = .create })
        case .relationshipTypes where relationshipTypesStore.canRead:
            RelationshipTypesListView(store: relationshipTypesStore, onCreate: { relationshipTypeSheet = .create })
        case .allergies where allergiesStore.canRead:
            AllergiesListView(store: allergiesStore, onCreate: { allergySheet = .create })
        case .diseases where diseasesStore.canRead:
            DiseasesListView(store: diseasesStore, onCreate: { diseaseSheet = .create })
        case .medicines where medicinesStore.canRead:
            MedicinesListView(store: medicinesStore, onCreate: { medicineSheet = .create })
        case .activityTypes where activityTypesStore.canRead:
            ActivityTypesListView(store: activityTypesStore, onCreate: { activityTypeSheet = .create })
        case .financeCategories where financeCategoriesStore.canRead:
            FinanceCategoriesListView(store: financeCategoriesStore, onCreate: { financeCategorySheet = .create })
        case .inventoryCategories where inventoryCategoriesStore.canRead:
            InventoryCategoriesListView(store: inventoryCategoriesStore, onCreate: { inventoryCategorySheet = .create })
        case .camporeeEventTypes where camporeeEventTypesStore.canRead:
            CamporeeEventTypesListView(store: camporeeEventTypesStore, onCreate: { camporeeEventTypeSheet = .create })
        case .honorCategories where honorCategoriesStore.canRead:
            HonorCategoriesListView(store: honorCategoriesStore, onCreate: { honorCategorySheet = .create })
        default:
            unavailableCatalog
        }
    }

    @ViewBuilder
    private var catalogDetail: some View {
        switch selection {
        case .clubIdeals:
            if let clubIdeal = clubIdealsStore.clubIdeals.first(where: { $0.id == clubIdealsStore.selectedClubIdealID }) {
                ClubIdealDetailView(
                    clubIdeal: clubIdeal,
                    clubTypeName: clubTypesStore.clubTypes.first(where: { $0.id == clubIdeal.clubTypeID })?.name,
                    canEdit: clubIdealsStore.canUpdate,
                    canDeactivate: clubIdealsStore.canDeactivate,
                    mutationState: clubIdealsStore.mutationState,
                    onEdit: { clubIdealSheet = .edit(clubIdeal) },
                    onDeactivate: { await clubIdealsStore.deactivate(clubIdeal) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "text.quote",
                    description: Text("Selecciona un elemento de ideales de club para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .relationshipTypes:
            if let relationshipType = relationshipTypesStore.relationshipTypes.first(where: { $0.id == relationshipTypesStore.selectedRelationshipTypeID }) {
                RelationshipTypeDetailView(
                    relationshipType: relationshipType,
                    canEdit: relationshipTypesStore.canUpdate,
                    canDeactivate: relationshipTypesStore.canDeactivate,
                    mutationState: relationshipTypesStore.mutationState,
                    onEdit: { relationshipTypeSheet = .edit(relationshipType) },
                    onDeactivate: { await relationshipTypesStore.deactivate(relationshipType) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "person.2",
                    description: Text("Selecciona un elemento de tipos de relación para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .allergies:
            if let allergy = allergiesStore.allergies.first(where: { $0.id == allergiesStore.selectedAllergyID }) {
                AllergyDetailView(
                    allergy: allergy,
                    canEdit: allergiesStore.canUpdate,
                    canDeactivate: allergiesStore.canDeactivate,
                    mutationState: allergiesStore.mutationState,
                    onEdit: { allergySheet = .edit(allergy) },
                    onDeactivate: { await allergiesStore.deactivate(allergy) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "allergens",
                    description: Text("Selecciona un elemento de alergias para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .diseases:
            if let disease = diseasesStore.diseases.first(where: { $0.id == diseasesStore.selectedDiseaseID }) {
                DiseaseDetailView(
                    disease: disease,
                    canEdit: diseasesStore.canUpdate,
                    canDeactivate: diseasesStore.canDeactivate,
                    mutationState: diseasesStore.mutationState,
                    onEdit: { diseaseSheet = .edit(disease) },
                    onDeactivate: { await diseasesStore.deactivate(disease) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "cross.case",
                    description: Text("Selecciona un elemento de enfermedades para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .medicines:
            if let medicine = medicinesStore.medicines.first(where: { $0.id == medicinesStore.selectedMedicineID }) {
                MedicineDetailView(
                    medicine: medicine,
                    canEdit: medicinesStore.canUpdate,
                    canDeactivate: medicinesStore.canDeactivate,
                    mutationState: medicinesStore.mutationState,
                    onEdit: { medicineSheet = .edit(medicine) },
                    onDeactivate: { await medicinesStore.deactivate(medicine) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "pills",
                    description: Text("Selecciona un elemento de medicamentos para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .activityTypes:
            if let activityType = activityTypesStore.activityTypes.first(where: { $0.id == activityTypesStore.selectedActivityTypeID }) {
                ActivityTypeDetailView(
                    activityType: activityType,
                    canEdit: activityTypesStore.canUpdate,
                    canDeactivate: activityTypesStore.canDeactivate,
                    mutationState: activityTypesStore.mutationState,
                    onEdit: { activityTypeSheet = .edit(activityType) },
                    onDeactivate: { await activityTypesStore.deactivate(activityType) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "figure.run",
                    description: Text("Selecciona un elemento de tipos de actividad para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .financeCategories:
            if let financeCategory = financeCategoriesStore.financeCategories.first(where: { $0.id == financeCategoriesStore.selectedFinanceCategoryID }) {
                FinanceCategoryDetailView(
                    financeCategory: financeCategory,
                    canEdit: financeCategoriesStore.canUpdate,
                    canDeactivate: financeCategoriesStore.canDeactivate,
                    mutationState: financeCategoriesStore.mutationState,
                    onEdit: { financeCategorySheet = .edit(financeCategory) },
                    onDeactivate: { await financeCategoriesStore.deactivate(financeCategory) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "banknote",
                    description: Text("Selecciona un elemento de categorías financieras para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .inventoryCategories:
            if let inventoryCategory = inventoryCategoriesStore.inventoryCategories.first(where: { $0.id == inventoryCategoriesStore.selectedInventoryCategoryID }) {
                InventoryCategoryDetailView(
                    inventoryCategory: inventoryCategory,
                    canEdit: inventoryCategoriesStore.canUpdate,
                    canDeactivate: inventoryCategoriesStore.canDeactivate,
                    mutationState: inventoryCategoriesStore.mutationState,
                    onEdit: { inventoryCategorySheet = .edit(inventoryCategory) },
                    onDeactivate: { await inventoryCategoriesStore.deactivate(inventoryCategory) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "shippingbox",
                    description: Text("Selecciona un elemento de categorías de inventario para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .camporeeEventTypes:
            if let camporeeEventType = camporeeEventTypesStore.camporeeEventTypes.first(where: { $0.id == camporeeEventTypesStore.selectedCamporeeEventTypeID }) {
                CamporeeEventTypeDetailView(
                    camporeeEventType: camporeeEventType,
                    canEdit: camporeeEventTypesStore.canUpdate,
                    canDeactivate: camporeeEventTypesStore.canDeactivate,
                    mutationState: camporeeEventTypesStore.mutationState,
                    onEdit: { camporeeEventTypeSheet = .edit(camporeeEventType) },
                    onDeactivate: { await camporeeEventTypesStore.deactivate(camporeeEventType) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "tent",
                    description: Text("Selecciona un elemento de eventos de camporee para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case .honorCategories:
            if let honorCategory = honorCategoriesStore.honorCategories.first(where: { $0.id == honorCategoriesStore.selectedHonorCategoryID }) {
                HonorCategoryDetailView(
                    honorCategory: honorCategory,
                    canEdit: honorCategoriesStore.canUpdate,
                    canDeactivate: honorCategoriesStore.canDeactivate,
                    mutationState: honorCategoriesStore.mutationState,
                    onEdit: { honorCategorySheet = .edit(honorCategory) },
                    onDeactivate: { await honorCategoriesStore.deactivate(honorCategory) }
                )
            } else {
                ContentUnavailableView(
                    "Selecciona un elemento",
                    systemImage: "medal",
                    description: Text("Selecciona un elemento de categorías de honores para ver sus detalles.")
                )
                .background(Color.sacdiaCanvas)
            }
        case nil:
            unavailableCatalog
        }
    }

    private var unavailableCatalog: some View {
        ContentUnavailableView(
            "Sin catálogos disponibles",
            systemImage: "lock",
            description: Text("Tu cuenta no tiene permisos para estos catálogos.")
        )
        .background(Color.sacdiaCanvas)
    }

    private func moduleLabel(title: LocalizedStringKey, symbol: String, color: Color) -> some View {
        Label(title, systemImage: symbol)
            .foregroundStyle(color)
            .frame(minHeight: DesignTokens.controlMinimumHeight)
    }

    private func reloadClubTypes() async {
        guard clubIdealsStore.canRead else { return }
        await clubTypesStore.load()
    }

    private func loadSelectedCatalog() async {
        switch selection {
        case .clubIdeals:
            guard case .idle = clubIdealsStore.state else { return }
            if case .idle = clubTypesStore.state {
                await clubTypesStore.load()
            }
            await clubIdealsStore.load()
        case .relationshipTypes:
            guard case .idle = relationshipTypesStore.state else { return }
            await relationshipTypesStore.load()
        case .allergies:
            guard case .idle = allergiesStore.state else { return }
            await allergiesStore.load()
        case .diseases:
            guard case .idle = diseasesStore.state else { return }
            await diseasesStore.load()
        case .medicines:
            guard case .idle = medicinesStore.state else { return }
            await medicinesStore.load()
        case .activityTypes:
            guard case .idle = activityTypesStore.state else { return }
            await activityTypesStore.load()
        case .financeCategories:
            guard case .idle = financeCategoriesStore.state else { return }
            await financeCategoriesStore.load()
        case .inventoryCategories:
            guard case .idle = inventoryCategoriesStore.state else { return }
            await inventoryCategoriesStore.load()
        case .camporeeEventTypes:
            guard case .idle = camporeeEventTypesStore.state else { return }
            await camporeeEventTypesStore.load()
        case .honorCategories:
            guard case .idle = honorCategoriesStore.state else { return }
            await honorCategoriesStore.load()
        case nil:
            return
        }
    }

    private func synchronizeStores(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        clubTypesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        clubIdealsStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        relationshipTypesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        allergiesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        diseasesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        medicinesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        activityTypesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        financeCategoriesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        inventoryCategoriesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        camporeeEventTypesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
        honorCategoriesStore.synchronize(authorization: authorization, networkAvailability: networkAvailability)
    }

    private func normalizeSelection(for authorization: AuthorizationContext) {
        if let selection, canRead(selection, authorization: authorization) { return }
        selection = Self.initialSelection(for: authorization)
    }

    private func canRead(_ module: ReferenceCatalogModule, authorization: AuthorizationContext) -> Bool {
        switch module {
        case .clubIdeals: clubIdealsStore.canRead
        case .relationshipTypes: relationshipTypesStore.canRead
        case .allergies: allergiesStore.canRead
        case .diseases: diseasesStore.canRead
        case .medicines: medicinesStore.canRead
        case .activityTypes: activityTypesStore.canRead
        case .financeCategories: financeCategoriesStore.canRead
        case .inventoryCategories: inventoryCategoriesStore.canRead
        case .camporeeEventTypes: camporeeEventTypesStore.canRead
        case .honorCategories: honorCategoriesStore.canRead
        }
    }

    private static func initialSelection(for authorization: AuthorizationContext) -> ReferenceCatalogModule? {
        guard authorization.isGlobalAdmin else { return nil }
        if authorization.can(.catalogsRead) { return .clubIdeals }
        if authorization.can(.camporeeEventTypesRead) { return .camporeeEventTypes }
        if authorization.can(.honorCategoriesRead) { return .honorCategories }
        return nil
    }
}
