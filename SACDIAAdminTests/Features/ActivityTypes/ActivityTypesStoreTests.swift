import Testing
@testable import SACDIAAdmin

@Suite("Estados de tipos de actividad")
@MainActor
struct ActivityTypesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = ActivityTypesFixtureRepository()
        let readOnly = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let store = ActivityTypesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "prueba")

        #expect(store.filteredActivityTypes.map(\.id) == [fixtureActivityType.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func rejectsCatalogPermissionsWithoutAnEligibleGlobalRole() async {
        let repository = ActivityTypesFixtureRepository()
        let permissionOnly = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["director-lf"]
        )
        let store = ActivityTypesListStore(
            repository: repository,
            authorization: permissionOnly,
            networkAvailability: .online
        )
        await store.load()

        #expect(!store.canRead)
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
        #expect(await repository.listCalls == 0)

        let form = ActivityTypeFormStore(
            activityType: fixtureActivityType,
            repository: repository,
            authorization: permissionOnly,
            networkAvailability: .online
        )
        form.draft.name = "Cambio bloqueado"
        #expect(!(await form.save()))
        if case let .failed(error) = form.mutationState {
            #expect(error.kind == .permission)
        } else {
            Issue.record("El formulario debe rechazar un rol global no elegible.")
        }
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedEdit() async {
        let repository = ActivityTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = ActivityTypeFormStore(
            activityType: fixtureActivityType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        #expect(await form.save())
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .succeeded)
    }

    @Test func doesNotIssueEmptyPatchWhenWhitespaceNormalizesToOriginal() async {
        let repository = ActivityTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = ActivityTypeFormStore(
            activityType: fixtureActivityType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Ibuprofeno  "
        form.draft.description = "  Antiinflamatorio  "

        #expect(await form.save())
        #expect(await repository.updateCalls == 0)
        #expect(form.draft == ActivityTypeDraft(activityType: fixtureActivityType))
        #expect(form.mutationState == .succeeded)
    }

    @Test func sendsOriginalDraftForPartialUpdateAndRejectsOfflineBeforeMutation() async {
        let repository = ActivityTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = ActivityTypeFormStore(
            activityType: fixtureActivityType,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.description = "Descripción actualizada"

        #expect(await form.save())
        #expect(await repository.lastOriginal?.description == "Antiinflamatorio")

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Nombre actualizado"
        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 1)
    }
}

private let fixtureActivityType = ActivityType(
    id: 7,
    code: "CULTO",
    name: "Ibuprofeno",
    description: "Antiinflamatorio",
    isActive: true
)

private actor ActivityTypesFixtureRepository: ActivityTypesRepository {
    var listCalls = 0
    var updateCalls = 0
    var deactivateCalls = 0
    var lastOriginal: ActivityTypeDraft?

    func listActivityTypes() async throws -> [ActivityType] {
        listCalls += 1
        [
            fixtureActivityType,
            ActivityType(
                id: 8,
                code: "REUNION",
                name: "Ibuprofeno",
                description: nil,
                isActive: false
            )
        ]
    }

    func createActivityType(_ draft: ActivityTypeDraft) async throws -> ActivityType {
        ActivityType(
            id: 9,
            code: draft.code,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func updateActivityType(
        id: ActivityType.ID,
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) async throws -> ActivityType {
        updateCalls += 1
        lastOriginal = original
        return ActivityType(
            id: id,
            code: draft.code,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            isActive: draft.isActive
        )
    }

    func deactivateActivityType(id: ActivityType.ID) async throws -> ActivityType {
        deactivateCalls += 1
        ActivityType(
            id: id,
            code: fixtureActivityType.code,
            name: fixtureActivityType.name,
            description: fixtureActivityType.description,
            isActive: false
        )
    }
}

@MainActor
extension ActivityTypesStoreTests {
    @Test func mapsInUseAndOfflineFailuresWithoutAttemptingMutation() async {
        #expect(activityTypeConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_ACTIVITY_TYPE_IN_USE",
            message: "in use",
            fieldViolations: []
        )) != nil)
        #expect(activityTypeConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_ACTIVITY_TYPE_NAME_CONFLICT",
            message: "name conflict",
            fieldViolations: []
        )) != nil)
        #expect(activityTypeConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_ACTIVITY_TYPE_CODE_CONFLICT",
            message: "code conflict",
            fieldViolations: []
        )) != nil)
        let notFound = mapActivityTypesError(APIError(
            kind: .server,
            statusCode: 404,
            code: "ADMIN_ACTIVITY_TYPE_NOT_FOUND",
            message: "not found",
            fieldViolations: []
        ))
        #expect(notFound.code == "ADMIN_ACTIVITY_TYPE_NOT_FOUND")

        let repository = ActivityTypesFixtureRepository()
        let editor = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsUpdate],
            globalRoles: ["admin"]
        )
        let form = ActivityTypeFormStore(
            activityType: fixtureActivityType,
            repository: repository,
            authorization: editor,
            networkAvailability: .offline
        )
        form.draft.name = "Cambio de red"

        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 0)
        if case let .failed(error) = form.mutationState {
            #expect(error.kind == .network)
        } else {
            Issue.record("El formulario offline debe conservar un error de red.")
        }

        let offlineStore = ActivityTypesListStore(
            repository: repository,
            authorization: editor,
            networkAvailability: .offline
        )
        await offlineStore.load()
        #expect(await repository.listCalls == 0)
        #expect(!(await offlineStore.deactivate(fixtureActivityType)))
        #expect(await repository.deactivateCalls == 0)
    }
}
