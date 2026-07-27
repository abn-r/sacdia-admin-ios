import Testing
@testable import SACDIAAdmin

@Suite("Estados de Distritos")
@MainActor
struct DistrictsStoreTests {
    @Test func loadsFiltersAndResolvesLocalFieldName() async {
        let store = makeStore()
        await store.load()
        store.query = ListQuery(text: "norte")

        #expect(store.filteredDistricts.map(\.id) == [21])
        #expect(store.localFieldName(for: 12) == "Campo Norte")
    }

    @Test func createUpdateAndDeactivateUsePublishedPermissions() async {
        let repository = DistrictsFixtureRepository()
        let authorization = AuthorizationContext(
            permissions: [
                .localFieldsRead,
                .districtsRead,
                .districtsCreate,
                .districtsUpdate,
                .districtsDelete
            ]
        )
        let store = DistrictsListStore(
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        let createForm = DistrictFormStore(
            district: nil,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        createForm.draft = DistrictDraft(
            name: "Distrito Sur",
            localFieldID: 12
        )
        #expect(await createForm.save()?.name == "Distrito Sur")

        let district = fixtureDistrict
        let editForm = DistrictFormStore(
            district: district,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        editForm.draft.name = "Distrito Central"
        #expect(await editForm.save()?.name == "Distrito Central")
        #expect(await store.deactivate(district))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func parentLookupFailsClosedWithoutLocalFieldsRead() async {
        let store = DistrictsListStore(
            repository: DistrictsFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.districtsRead, .districtsCreate]
            ),
            networkAvailability: .online
        )
        await store.load()

        #expect(store.districts.count == 1)
        #expect(store.localFields.isEmpty)
        #expect(store.canCreate == false)
    }

    private func makeStore() -> DistrictsListStore {
        DistrictsListStore(
            repository: DistrictsFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.localFieldsRead, .districtsRead]
            ),
            networkAvailability: .online
        )
    }
}

private let fixtureDistrict = District(
    id: 21,
    name: "Distrito Norte",
    localFieldID: 12,
    isActive: true
)

private actor DistrictsFixtureRepository: DistrictsRepository {
    var deactivateCalls = 0

    func listDistricts(
        filters: DistrictListFilters
    ) async throws -> [District] {
        [fixtureDistrict]
    }

    func listLocalFieldOptions() async throws -> [DistrictLocalFieldOption] {
        [
            DistrictLocalFieldOption(
                dto: DistrictLocalFieldOptionDTO(
                    id: 12,
                    name: "Campo Norte",
                    active: true
                )
            )
        ]
    }

    func createDistrict(
        _ draft: DistrictDraft
    ) async throws -> District {
        makeDistrict(id: 22, draft: draft)
    }

    func updateDistrict(
        id: District.ID,
        draft: DistrictDraft
    ) async throws -> District {
        makeDistrict(id: id, draft: draft)
    }

    func deactivateDistrict(
        id: District.ID
    ) async throws -> District {
        deactivateCalls += 1
        return District(
            id: id,
            name: fixtureDistrict.name,
            localFieldID: fixtureDistrict.localFieldID,
            isActive: false
        )
    }

    private func makeDistrict(
        id: Int,
        draft: DistrictDraft
    ) -> District {
        District(
            id: id,
            name: draft.name,
            localFieldID: draft.localFieldID ?? 0,
            isActive: draft.isActive
        )
    }
}
