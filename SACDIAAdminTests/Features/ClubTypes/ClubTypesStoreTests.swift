import Testing
@testable import SACDIAAdmin

@Suite("Estados de tipos de club")
@MainActor
struct ClubTypesStoreTests {
    @Test func filtersTheBoundedListLocally() async {
        let store = ClubTypesListStore(
            repository: ClubTypesFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.catalogsRead],
                globalRoles: ["admin"]
            ),
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "conq")

        #expect(store.filteredClubTypes.map(\.id) == [7])
    }

    @Test func rejectsCatalogCapabilitiesWithoutGlobalAdminRole() async {
        let capabilityOnly = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate]
        )
        let store = ClubTypesListStore(
            repository: ClubTypesFixtureRepository(),
            authorization: capabilityOnly,
            networkAvailability: .online
        )
        let form = ClubTypeFormStore(
            clubType: fixtureClubType,
            repository: ClubTypesFixtureRepository(),
            authorization: capabilityOnly,
            networkAvailability: .online
        )
        form.draft.name = "Conquistadores actualizados"

        #expect(!store.canRead)
        #expect(!store.canUpdate)
        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }

    @Test func respectsSuperAdminOnlyCreateAndDeleteRules() async {
        let repository = ClubTypesFixtureRepository()
        let admin = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["admin"]
        )
        let adminStore = ClubTypesListStore(
            repository: repository,
            authorization: admin,
            networkAvailability: .online
        )
        #expect(adminStore.canCreate == false)
        #expect(adminStore.canDeactivate == false)
        #expect(adminStore.canUpdate)

        let superAdmin = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["super-admin"]
        )
        let superAdminStore = ClubTypesListStore(
            repository: repository,
            authorization: superAdmin,
            networkAvailability: .online
        )
        #expect(superAdminStore.canCreate)
        #expect(superAdminStore.canDeactivate)

        let form = ClubTypeFormStore(
            clubType: nil,
            repository: repository,
            authorization: superAdmin,
            networkAvailability: .online
        )
        form.draft = ClubTypeDraft(name: "Aventureros")
        #expect(await form.save()?.name == "Aventureros")
        #expect(await superAdminStore.deactivate(fixtureClubType))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func preservesDirtyFormAndRejectsMissingPermission() async {
        let form = ClubTypeFormStore(
            clubType: fixtureClubType,
            repository: ClubTypesFixtureRepository(),
            authorization: .unavailable,
            networkAvailability: .online
        )
        form.draft.name = "Conquistadores actualizados"

        #expect(form.isDirty)
        #expect(await form.save() == nil)
    }
}

private let fixtureClubType = ClubType(
    id: 7,
    name: "Conquistadores",
    isActive: true
)

private actor ClubTypesFixtureRepository: ClubTypesRepository {
    var deactivateCalls = 0

    func listClubTypes() async throws -> [ClubType] {
        [fixtureClubType, ClubType(id: 8, name: "Aventureros", isActive: false)]
    }

    func createClubType(_ draft: ClubTypeDraft) async throws -> ClubType {
        ClubType(id: 9, name: draft.name, isActive: draft.isActive)
    }

    func updateClubType(id: ClubType.ID, draft: ClubTypeDraft) async throws -> ClubType {
        ClubType(id: id, name: draft.name, isActive: draft.isActive)
    }

    func deactivateClubType(id: ClubType.ID) async throws -> ClubType {
        deactivateCalls += 1
        return ClubType(id: id, name: fixtureClubType.name, isActive: false)
    }
}
