import Testing
@testable import SACDIAAdmin

@Suite("Estados de ideales de club")
@MainActor
struct ClubIdealsStoreTests {
    @Test func filtersListAndRespectsSuperAdminOnlyCreateAndDeleteRules() async {
        let repository = ClubIdealsFixtureRepository()
        let admin = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["admin"]
        )
        let adminStore = ClubIdealsListStore(
            repository: repository,
            authorization: admin,
            networkAvailability: .online
        )
        await adminStore.load()
        adminStore.query = ListQuery(text: "leal")
        #expect(adminStore.filteredClubIdeals.map(\.id) == [7])
        #expect(!adminStore.canCreate)
        #expect(!adminStore.canDeactivate)
        #expect(adminStore.canUpdate)

        let superAdmin = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["super-admin"]
        )
        let superAdminStore = ClubIdealsListStore(
            repository: repository,
            authorization: superAdmin,
            networkAvailability: .online
        )
        #expect(superAdminStore.canCreate)
        #expect(superAdminStore.canDeactivate)
        #expect(await superAdminStore.deactivate(fixtureClubIdeal))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func updateUsesOriginalDraftForPartialMutationAndOfflineFailsBeforeRepository() async {
        let repository = ClubIdealsFixtureRepository()
        let superAdmin = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate],
            globalRoles: ["super-admin"]
        )
        let form = ClubIdealFormStore(
            clubIdeal: fixtureClubIdeal,
            repository: repository,
            authorization: superAdmin,
            networkAvailability: .online
        )
        form.draft.idealOrder = 2
        #expect(await form.save()?.idealOrder == 2)
        #expect(await repository.lastOriginal?.idealOrder == 1)

        form.synchronize(authorization: superAdmin, networkAvailability: .offline)
        form.draft.name = "Lealtad"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 1)
    }

    @Test func rejectsCatalogMutationWithoutGlobalAdminRole() async {
        let form = ClubIdealFormStore(
            clubIdeal: fixtureClubIdeal,
            repository: ClubIdealsFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.catalogsUpdate]),
            networkAvailability: .online
        )
        form.draft.name = "Club ideal actualizado"

        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }
}

private let fixtureClubIdeal = ClubIdeal(
    id: 7,
    name: "Leal",
    ideal: "Ser leal a Dios.",
    clubTypeID: 3,
    idealOrder: 1,
    isActive: true
)

private actor ClubIdealsFixtureRepository: ClubIdealsRepository {
    var deactivateCalls = 0
    var updateCalls = 0
    var lastOriginal: ClubIdealDraft?

    func listClubIdeals() async throws -> [ClubIdeal] {
        [fixtureClubIdeal, ClubIdeal(
            id: 8,
            name: "Servicio",
            ideal: nil,
            clubTypeID: 3,
            idealOrder: 2,
            isActive: false
        )]
    }

    func createClubIdeal(_ draft: ClubIdealDraft) async throws -> ClubIdeal {
        ClubIdeal(
            id: 9,
            name: draft.name,
            ideal: draft.ideal,
            clubTypeID: draft.clubTypeID ?? 0,
            idealOrder: draft.idealOrder ?? 0,
            isActive: draft.isActive
        )
    }

    func updateClubIdeal(
        id: ClubIdeal.ID,
        draft: ClubIdealDraft,
        original: ClubIdealDraft
    ) async throws -> ClubIdeal {
        updateCalls += 1
        lastOriginal = original
        return ClubIdeal(
            id: id,
            name: draft.name,
            ideal: draft.ideal.nilIfEmptyForFixture,
            clubTypeID: original.clubTypeID ?? 0,
            idealOrder: draft.idealOrder ?? 0,
            isActive: draft.isActive
        )
    }

    func deactivateClubIdeal(id: ClubIdeal.ID) async throws -> ClubIdeal {
        deactivateCalls += 1
        return ClubIdeal(
            id: id,
            name: fixtureClubIdeal.name,
            ideal: fixtureClubIdeal.ideal,
            clubTypeID: fixtureClubIdeal.clubTypeID,
            idealOrder: fixtureClubIdeal.idealOrder,
            isActive: false
        )
    }
}

private extension String {
    var nilIfEmptyForFixture: String? { isEmpty ? nil : self }
}
