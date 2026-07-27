import Testing
@testable import SACDIAAdmin

@Suite("Estados de Campos Locales")
@MainActor
struct LocalFieldsStoreTests {
    @Test func loadsFiltersAndResolvesUnionName() async {
        let store = makeStore()
        await store.load()
        store.query = ListQuery(text: "cn")

        #expect(store.filteredLocalFields.map(\.id) == [12])
        #expect(store.unionName(for: 7) == "Unión Mexicana")
    }

    @Test func createUpdateAndDeactivateUsePublishedPermissions() async {
        let repository = LocalFieldsFixtureRepository()
        let authorization = AuthorizationContext(
            permissions: [
                .unionsRead,
                .localFieldsRead,
                .localFieldsCreate,
                .localFieldsUpdate,
                .localFieldsDelete
            ]
        )
        let store = LocalFieldsListStore(
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        let createForm = LocalFieldFormStore(
            localField: nil,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        createForm.draft = LocalFieldDraft(
            name: "Campo Sur",
            abbreviation: "CS",
            unionID: 7
        )
        #expect(await createForm.save()?.abbreviation == "CS")

        let localField = fixtureLocalField
        let editForm = LocalFieldFormStore(
            localField: localField,
            repository: repository,
            authorization: authorization,
            networkAvailability: .online
        )
        editForm.draft.name = "Campo Central"
        #expect(await editForm.save()?.name == "Campo Central")
        #expect(await store.deactivate(localField))
        #expect(await repository.deactivateCalls == 1)
    }

    @Test func parentLookupFailsClosedWithoutUnionsRead() async {
        let store = LocalFieldsListStore(
            repository: LocalFieldsFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.localFieldsRead, .localFieldsCreate]
            ),
            networkAvailability: .online
        )
        await store.load()

        #expect(store.localFields.count == 1)
        #expect(store.unions.isEmpty)
        #expect(store.canCreate == false)
    }

    private func makeStore() -> LocalFieldsListStore {
        LocalFieldsListStore(
            repository: LocalFieldsFixtureRepository(),
            authorization: AuthorizationContext(
                permissions: [.unionsRead, .localFieldsRead]
            ),
            networkAvailability: .online
        )
    }
}

private let fixtureLocalField = LocalField(
    id: 12,
    name: "Campo Norte",
    abbreviation: "CN",
    unionID: 7,
    isActive: true
)

private actor LocalFieldsFixtureRepository: LocalFieldsRepository {
    var deactivateCalls = 0

    func listLocalFields(
        filters: LocalFieldListFilters
    ) async throws -> [LocalField] {
        [fixtureLocalField]
    }

    func listUnionOptions() async throws -> [LocalFieldUnionOption] {
        [
            LocalFieldUnionOption(
                dto: LocalFieldUnionOptionDTO(
                    id: 7,
                    name: "Unión Mexicana",
                    abbreviation: "UMN",
                    active: true
                )
            )
        ]
    }

    func createLocalField(
        _ draft: LocalFieldDraft
    ) async throws -> LocalField {
        makeLocalField(id: 13, draft: draft)
    }

    func updateLocalField(
        id: LocalField.ID,
        draft: LocalFieldDraft
    ) async throws -> LocalField {
        makeLocalField(id: id, draft: draft)
    }

    func deactivateLocalField(
        id: LocalField.ID
    ) async throws -> LocalField {
        deactivateCalls += 1
        return LocalField(
            id: id,
            name: fixtureLocalField.name,
            abbreviation: fixtureLocalField.abbreviation,
            unionID: fixtureLocalField.unionID,
            isActive: false
        )
    }

    private func makeLocalField(
        id: Int,
        draft: LocalFieldDraft
    ) -> LocalField {
        LocalField(
            id: id,
            name: draft.name,
            abbreviation: draft.abbreviation,
            unionID: draft.unionID ?? 0,
            isActive: draft.isActive
        )
    }
}
