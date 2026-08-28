import Testing
@testable import SACDIAAdmin

@Suite("Estados de alergias")
@MainActor
struct AllergiesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = AllergiesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let store = AllergiesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "prueba")

        #expect(store.filteredAllergies.map(\.id) == [fixtureAllergy.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedEdit() async {
        let repository = AllergiesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = AllergyFormStore(
            allergy: fixtureAllergy,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func doesNotIssueEmptyPatchWhenWhitespaceNormalizesToOriginal() async {
        let repository = AllergiesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = AllergyFormStore(
            allergy: fixtureAllergy,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Polen  "
        form.draft.description = "  Descripción de prueba  "

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func sendsOriginalDraftForPartialUpdateAndRejectsOfflineBeforeMutation() async {
        let repository = AllergiesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = AllergyFormStore(
            allergy: fixtureAllergy,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.description = "Descripción actualizada"

        #expect(await form.save()?.description == "Descripción actualizada")
        #expect(await repository.lastOriginal?.description == "Descripción de prueba")

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Nombre actualizado"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 1)
    }

    @Test func rejectsCatalogMutationWithoutGlobalAdminRole() async {
        let form = AllergyFormStore(
            allergy: fixtureAllergy,
            repository: AllergiesFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.catalogsUpdate]),
            networkAvailability: .online
        )
        form.draft.name = "Alergia actualizada"

        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }
}

private let fixtureAllergy = Allergy(
    id: 7,
    name: "Polen",
    description: "Descripción de prueba",
    isActive: true
)

private actor AllergiesFixtureRepository: AllergiesRepository {
    var updateCalls = 0
    var lastOriginal: AllergyDraft?

    func listAllergies() async throws -> [Allergy] {
        [
            fixtureAllergy,
            Allergy(
                id: 8,
                name: "Polen",
                description: nil,
                isActive: false
            )
        ]
    }

    func createAllergy(_ draft: AllergyDraft) async throws -> Allergy {
        Allergy(
            id: 9,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func updateAllergy(
        id: Allergy.ID,
        draft: AllergyDraft,
        original: AllergyDraft
    ) async throws -> Allergy {
        updateCalls += 1
        lastOriginal = original
        return Allergy(
            id: id,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func deactivateAllergy(id: Allergy.ID) async throws -> Allergy {
        Allergy(
            id: id,
            name: fixtureAllergy.name,
            description: fixtureAllergy.description,
            isActive: false
        )
    }
}

@MainActor
extension AllergiesStoreTests {
    @Test func mapsInUseAndOfflineFailuresWithoutAttemptingMutation() async {
        #expect(allergyConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_ALLERGY_IN_USE",
            message: "in use",
            fieldViolations: []
        )) != nil)
        let notFound = mapAllergiesError(APIError(
            kind: .server,
            statusCode: 404,
            code: "ADMIN_ALLERGY_NOT_FOUND",
            message: "not found",
            fieldViolations: []
        ))
        #expect(notFound.code == "ADMIN_ALLERGY_NOT_FOUND")

        let repository = AllergiesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = AllergyFormStore(
            allergy: fixtureAllergy,
            repository: repository,
            authorization: editor,
            networkAvailability: .offline
        )
        form.draft.name = "Cambio de red"

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        if case let .failed(error) = form.mutationState {
            #expect(error.kind == .network)
        } else {
            Issue.record("El formulario offline debe conservar un error de red.")
        }
    }
}
