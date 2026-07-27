import Testing
@testable import SACDIAAdmin

@Suite("Estados de Iglesias")
@MainActor
struct ChurchesStoreTests {
    @Test func loadsFiltersAndResolvesDistrictName() async {
        let store = makeStore()
        await store.load()
        store.query = ListQuery(text: "norte")

        #expect(store.filteredChurches.map(\.id) == [31])
        #expect(store.districtName(for: 21) == "Distrito Norte")
    }

    @Test func createUpdateAndDeactivateUsePublishedPermissions() async {
        let repository = ChurchesFixtureRepository()
        let authorization = AuthorizationContext(
            permissions: [
                .districtsRead,
                .churchesRead,
                .churchesCreate,
                .churchesUpdate,
                .churchesDelete
            ]
        )
        let store = ChurchesListStore(
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        let createForm = ChurchFormStore(
            church: nil,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        createForm.draft = ChurchDraft(
            name: "Iglesia Sur",
            districtID: 21
        )
        #expect(await createForm.save()?.name == "Iglesia Sur")

        let church = fixtureChurch
        let editForm = ChurchFormStore(
            church: church,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        editForm.draft.name = "Iglesia Central"
        #expect(await editForm.save()?.name == "Iglesia Central")
        #expect(await store.deactivate(church))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func parentLookupFailsClosedWithoutDistrictsRead() async {
        let store = ChurchesListStore(
            repository: ChurchesFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.churchesRead, .churchesCreate]
            ),
            networkAvailability: .online
        )
        await store.load()

        #expect(store.churches.count == 1)
        #expect(store.districts.isEmpty)
        #expect(store.canCreate == false)
    }

    private func makeStore() -> ChurchesListStore {
        ChurchesListStore(
            repository: ChurchesFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.districtsRead, .churchesRead]
            ),
            networkAvailability: .online
        )
    }
}

private let fixtureChurch = Church(
    id: 31,
    name: "Iglesia Norte",
    districtID: 21,
    isActive: true
)

private actor ChurchesFixtureRepository: ChurchesRepository {
    var deactivateCalls = 0

    func listChurches(
        filters: ChurchListFilters
    ) async throws -> [Church] {
        [fixtureChurch]
    }

    func listDistrictOptions() async throws -> [ChurchDistrictOption] {
        [
            ChurchDistrictOption(
                dto: ChurchDistrictOptionDTO(
                    id: 21,
                    name: "Distrito Norte",
                    active: true
                )
            )
        ]
    }

    func createChurch(
        _ draft: ChurchDraft
    ) async throws -> Church {
        makeChurch(id: 32, draft: draft)
    }

    func updateChurch(
        id: Church.ID,
        draft: ChurchDraft
    ) async throws -> Church {
        makeChurch(id: id, draft: draft)
    }

    func deactivateChurch(
        id: Church.ID
    ) async throws -> Church {
        deactivateCalls += 1
        return Church(
            id: id,
            name: fixtureChurch.name,
            districtID: fixtureChurch.districtID,
            isActive: false
        )
    }

    private func makeChurch(
        id: Int,
        draft: ChurchDraft
    ) -> Church {
        Church(
            id: id,
            name: draft.name,
            districtID: draft.districtID ?? 0,
            isActive: draft.isActive
        )
    }
}
