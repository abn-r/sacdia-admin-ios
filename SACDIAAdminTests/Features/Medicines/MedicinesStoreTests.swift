import Testing
@testable import SACDIAAdmin

@Suite("Estados de medicamentos")
@MainActor
struct MedicinesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = MedicinesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let store = MedicinesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "prueba")

        #expect(store.filteredMedicines.map(\.id) == [fixtureMedicine.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedEdit() async {
        let repository = MedicinesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = MedicineFormStore(
            medicine: fixtureMedicine,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func doesNotIssueEmptyPatchWhenWhitespaceNormalizesToOriginal() async {
        let repository = MedicinesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = MedicineFormStore(
            medicine: fixtureMedicine,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Ibuprofeno  "
        form.draft.description = "  Antiinflamatorio  "

        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .idle)
    }

    @Test func sendsOriginalDraftForPartialUpdateAndRejectsOfflineBeforeMutation() async {
        let repository = MedicinesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = MedicineFormStore(
            medicine: fixtureMedicine,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.description = "Descripción actualizada"

        #expect(await form.save()?.description == "Descripción actualizada")
        #expect(await repository.lastOriginal?.description == "Antiinflamatorio")

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Nombre actualizado"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 1)
    }

    @Test func rejectsCatalogMutationWithoutGlobalAdminRole() async {
        let form = MedicineFormStore(
            medicine: fixtureMedicine,
            repository: MedicinesFixtureRepository(),
            authorization: AuthorizationContext(permissions: [.catalogsUpdate]),
            networkAvailability: .online
        )
        form.draft.name = "Medicines actualizados"

        #expect(await form.save() == nil)
        #expect(form.mutationState == .failed(permissionError))
    }
}

private let fixtureMedicine = Medicine(
    id: 7,
    name: "Ibuprofeno",
    description: "Antiinflamatorio",
    isActive: true
)

private actor MedicinesFixtureRepository: MedicinesRepository {
    var updateCalls = 0
    var lastOriginal: MedicineDraft?

    func listMedicines() async throws -> [Medicine] {
        [
            fixtureMedicine,
            Medicine(
                id: 8,
                name: "Ibuprofeno",
                description: nil,
                isActive: false
            )
        ]
    }

    func createMedicine(_ draft: MedicineDraft) async throws -> Medicine {
        Medicine(
            id: 9,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func updateMedicine(
        id: Medicine.ID,
        draft: MedicineDraft,
        original: MedicineDraft
    ) async throws -> Medicine {
        updateCalls += 1
        lastOriginal = original
        return Medicine(
            id: id,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func deactivateMedicine(id: Medicine.ID) async throws -> Medicine {
        Medicine(
            id: id,
            name: fixtureMedicine.name,
            description: fixtureMedicine.description,
            isActive: false
        )
    }
}

@MainActor
extension MedicinesStoreTests {
    @Test func mapsInUseAndOfflineFailuresWithoutAttemptingMutation() async {
        #expect(medicineConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_MEDICINE_IN_USE",
            message: "in use",
            fieldViolations: []
        )) != nil)
        let notFound = mapMedicinesError(APIError(
            kind: .server,
            statusCode: 404,
            code: "ADMIN_MEDICINE_NOT_FOUND",
            message: "not found",
            fieldViolations: []
        ))
        #expect(notFound.code == "ADMIN_MEDICINE_NOT_FOUND")

        let repository = MedicinesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = MedicineFormStore(
            medicine: fixtureMedicine,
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
