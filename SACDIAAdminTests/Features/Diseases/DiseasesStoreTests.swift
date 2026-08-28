import Testing
@testable import SACDIAAdmin

@Suite("Estados de enfermedades")
@MainActor
struct DiseasesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = DiseasesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let store = DiseasesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "prueba")

        #expect(store.filteredDiseases.map(\.id) == [fixtureDisease.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedEdit() async {
        let repository = DiseasesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = DiseaseFormStore(
            disease: fixtureDisease,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func doesNotIssueEmptyPatchWhenWhitespaceNormalizesToOriginal() async {
        let repository = DiseasesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = DiseaseFormStore(
            disease: fixtureDisease,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Asma  "
        form.draft.description = "  Enfermedad respiratoria  "

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func sendsOriginalDraftForPartialUpdateAndRejectsOfflineBeforeMutation() async {
        let repository = DiseasesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = DiseaseFormStore(
            disease: fixtureDisease,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.description = "Descripción actualizada"

        #expect(await form.save()?.description == "Descripción actualizada")
        #expect(await repository.lastOriginal?.description == "Enfermedad respiratoria")

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Nombre actualizado"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 1)
    }

    @Test func rejectsCatalogMutationWithoutGlobalAdminRole() async {
        let form = DiseaseFormStore(
            disease: fixtureDisease,
            repository: DiseasesFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.catalogsUpdate]),
            networkAvailability: .online
        )
        form.draft.name = "Enfermedad actualizada"

        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }
}

private let fixtureDisease = Disease(
    id: 7,
    name: "Asma",
    description: "Enfermedad respiratoria",
    isActive: true
)

private actor DiseasesFixtureRepository: DiseasesRepository {
    var updateCalls = 0
    var lastOriginal: DiseaseDraft?

    func listDiseases() async throws -> [Disease] {
        [
            fixtureDisease,
            Disease(
                id: 8,
                name: "Asma",
                description: nil,
                isActive: false
            )
        ]
    }

    func createDisease(_ draft: DiseaseDraft) async throws -> Disease {
        Disease(
            id: 9,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func updateDisease(
        id: Disease.ID,
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) async throws -> Disease {
        updateCalls += 1
        lastOriginal = original
        return Disease(
            id: id,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func deactivateDisease(id: Disease.ID) async throws -> Disease {
        Disease(
            id: id,
            name: fixtureDisease.name,
            description: fixtureDisease.description,
            isActive: false
        )
    }
}

@MainActor
extension DiseasesStoreTests {
    @Test func mapsInUseAndOfflineFailuresWithoutAttemptingMutation() async {
        #expect(diseaseConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_DISEASE_IN_USE",
            message: "in use",
            fieldViolations: []
        )) != nil)
        let notFound = mapDiseasesError(APIError(
            kind: .server,
            statusCode: 404,
            code: "ADMIN_DISEASE_NOT_FOUND",
            message: "not found",
            fieldViolations: []
        ))
        #expect(notFound.code == "ADMIN_DISEASE_NOT_FOUND")

        let repository = DiseasesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = DiseaseFormStore(
            disease: fixtureDisease,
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
