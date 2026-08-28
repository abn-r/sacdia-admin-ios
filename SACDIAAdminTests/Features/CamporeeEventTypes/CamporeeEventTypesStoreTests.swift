import Testing
@testable import SACDIAAdmin

@Suite("Estados de tipos de evento de camporee")
@MainActor
struct CamporeeEventTypesStoreTests {
    @Test func requiresGlobalAdminAndDedicatedPermissions() async {
        let repository = CamporeeEventTypesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [CamporeeEventTypesPermissions.read],
            globalRoles: ["admin"]
        )
        let store = CamporeeEventTypesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "spiritual")

        #expect(store.filteredCamporeeEventTypes.map(\.id) == [fixtureCamporeeEventType.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)

        let permissionOnly = CamporeeEventTypesListStore(
            repository: repository,
            authorization: AuthorizationContext(
                permissions: [CamporeeEventTypesPermissions.read],
                globalRoles: ["director-lf"]
            ),
            networkAvailability: .online
        )
        await permissionOnly.load()
        #expect(!permissionOnly.canRead)
        #expect(await repository.listCalls == 1)
    }

    @Test func doesNotIssueNoOpPatchAndRejectsOfflineMutation() async {
        let repository = CamporeeEventTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [CamporeeEventTypesPermissions.update],
            globalRoles: ["admin"]
        )
        let form = CamporeeEventTypeFormStore(
            camporeeEventType: fixtureCamporeeEventType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save())
        #expect(await repository.updateCalls == 0)

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Nuevo nombre"
        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 0)
    }

    @Test func mapsBackendInUseConflictByStatusAndCode() {
        #expect(camporeeEventTypeConflictMessage(APIError(
            kind: .conflict,
            statusCode: 409,
            code: "ADMIN_CAMPOREE_EVENT_TYPE_NOT_FOUND",
            message: "in use",
            fieldViolations: []
        )) == "No se puede desactivar porque está en uso por eventos activos.")
    }
}

private let fixtureCamporeeEventType = CamporeeEventType(
    id: 7,
    code: "spiritual",
    name: "Espiritual",
    description: "Devocional",
    displayOrder: 1,
    isActive: true
)

private actor CamporeeEventTypesFixtureRepository: CamporeeEventTypesRepository {
    var listCalls = 0
    var updateCalls = 0

    func listCamporeeEventTypes() async throws -> [CamporeeEventType] {
        listCalls += 1
        [fixtureCamporeeEventType]
    }

    func createCamporeeEventType(_ draft: CamporeeEventTypeDraft) async throws -> CamporeeEventType {
        CamporeeEventType(id: 8, code: draft.code, name: draft.name, description: draft.description, displayOrder: draft.displayOrder, isActive: draft.isActive)
    }

    func updateCamporeeEventType(id: CamporeeEventType.ID, draft: CamporeeEventTypeDraft, original: CamporeeEventTypeDraft) async throws -> CamporeeEventType {
        updateCalls += 1
        return CamporeeEventType(id: id, code: draft.code, name: draft.name, description: draft.description, displayOrder: draft.displayOrder, isActive: draft.isActive)
    }

    func deactivateCamporeeEventType(id: CamporeeEventType.ID) async throws -> CamporeeEventType {
        CamporeeEventType(id: id, code: fixtureCamporeeEventType.code, name: fixtureCamporeeEventType.name, description: fixtureCamporeeEventType.description, displayOrder: fixtureCamporeeEventType.displayOrder, isActive: false)
    }
}
