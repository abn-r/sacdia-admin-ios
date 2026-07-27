import Testing
@testable import SACDIAAdmin

@Suite("Estados de Unions")
@MainActor
struct UnionsStoreTests {
    @Test func loadsFiltersAndResolvesParentNames() async {
        let store = makeStore()
        await store.load()
        store.query = ListQuery(text: "umn")

        #expect(store.filteredUnions.map(\.id) == [7])
        #expect(store.countryName(for: 1) == "México")
        #expect(store.divisionName(for: 2) == "División Interamericana")
    }

    @Test func createUpdateAndDeactivateUsePublishedPermissions() async {
        let repository = UnionsFixtureRepository()
        let authorization = AuthorizationContext(
            permissions: [
                .countriesRead,
                .unionsRead,
                .unionsCreate,
                .unionsUpdate,
                .unionsDelete
            ]
        )
        let store = UnionsListStore(
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        let createForm = UnionFormStore(
            union: nil,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        createForm.draft = UnionDraft(
            name: "Unión Sur",
            abbreviation: "US",
            countryID: 1,
            divisionID: 2
        )
        #expect(await createForm.save()?.abbreviation == "US")

        let union = fixtureUnion
        let editForm = UnionFormStore(
            union: union,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        editForm.draft.name = "Unión Norte"
        #expect(await editForm.save()?.name == "Unión Norte")
        #expect(await store.deactivate(union))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func parentLookupsFailClosedWithoutCountriesRead() async {
        let store = UnionsListStore(
            repository: UnionsFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.unionsRead, .unionsCreate]),
            networkAvailability: .online
        )
        await store.load()

        #expect(store.unions.count == 1)
        #expect(store.countries.isEmpty)
        #expect(store.canCreate == false)
    }

    private func makeStore() -> UnionsListStore {
        UnionsListStore(
            repository: UnionsFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.countriesRead, .unionsRead]
            ),
            networkAvailability: .online
        )
    }
}

private let fixtureUnion = Union(
    id: 7,
    name: "Unión Mexicana",
    abbreviation: "UMN",
    countryID: 1,
    divisionID: 2,
    isActive: true
)

private actor UnionsFixtureRepository: UnionsRepository {
    var deactivateCalls = 0

    func listUnions(filters: UnionListFilters) async throws -> [Union] {
        [fixtureUnion]
    }

    func listCountryOptions() async throws -> [UnionCountryOption] {
        [
            UnionCountryOption(
                dto: UnionCountryOptionDTO(
                    id: 1,
                    name: "México",
                    active: true
                )
            )
        ]
    }

    func listDivisionOptions() async throws -> [UnionDivisionOption] {
        [
            UnionDivisionOption(
                dto: UnionDivisionOptionDTO(
                    id: 2,
                    name: "División Interamericana",
                    abbreviation: "DIA",
                    active: true
                )
            )
        ]
    }

    func createUnion(_ draft: UnionDraft) async throws -> Union {
        makeUnion(id: 8, draft: draft)
    }

    func updateUnion(id: Union.ID, draft: UnionDraft) async throws -> Union {
        makeUnion(id: id, draft: draft)
    }

    func deactivateUnion(id: Union.ID) async throws -> Union {
        deactivateCalls += 1
        return Union(
            id: id,
            name: fixtureUnion.name,
            abbreviation: fixtureUnion.abbreviation,
            countryID: fixtureUnion.countryID,
            divisionID: fixtureUnion.divisionID,
            isActive: false
        )
    }

    private func makeUnion(id: Int, draft: UnionDraft) -> Union {
        Union(
            id: id,
            name: draft.name,
            abbreviation: draft.abbreviation,
            countryID: draft.countryID ?? 0,
            divisionID: draft.divisionID ?? 0,
            isActive: draft.isActive
        )
    }
}
