import Testing
@testable import SACDIAAdmin

@Suite("Estados de categorías financieras")
@MainActor
struct FinanceCategoriesStoreTests {
    @Test func filtersListAndRespectsCatalogRBAC() async {
        let repository = FinanceCategoriesFixtureRepository()
        let readOnly = AuthorizationContext(permissions: [.catalogsRead], globalRoles: ["admin"])
        let store = FinanceCategoriesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "ingreso")

        #expect(store.filteredFinanceCategories.map(\.id) == [fixtureFinanceCategory.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)
    }

    @Test func rejectsCatalogPermissionsWithoutAnEligibleGlobalRole() async {
        let repository = FinanceCategoriesFixtureRepository()
        let permissionOnly = AuthorizationContext(
            permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
            globalRoles: ["director-lf"]
        )
        let store = FinanceCategoriesListStore(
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
    }

    @Test func doesNotIssueEmptyPatchForAnUnchangedNormalizedEdit() async {
        let repository = FinanceCategoriesFixtureRepository()
        let editor = AuthorizationContext(permissions: [.catalogsRead, .catalogsUpdate], globalRoles: ["admin"])
        let form = FinanceCategoryFormStore(
            financeCategory: fixtureFinanceCategory,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Diezmos  "
        form.draft.description = "  Ingresos locales  "

        #expect(await form.save())
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .succeeded)
    }

    @Test func sendsOriginalDraftAndRejectsOfflineBeforeMutation() async {
        let repository = FinanceCategoriesFixtureRepository()
        let editor = AuthorizationContext(permissions: [.catalogsRead, .catalogsUpdate], globalRoles: ["super-admin"])
        let form = FinanceCategoryFormStore(
            financeCategory: fixtureFinanceCategory,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.type = FinanceCategoryType.expense.rawValue

        #expect(await form.save())
        #expect(await repository.lastOriginal?.type == FinanceCategoryType.income.rawValue)

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Cambio de red"
        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 1)
    }

    @Test func mapsNameConflictNotFoundAndOfflineWithoutAttemptingMutation() async {
        #expect(financeCategoryConflictMessage(APIError(
            kind: .server,
            statusCode: 409,
            code: "ADMIN_FINANCE_CATEGORY_NAME_CONFLICT",
            message: "conflict",
            fieldViolations: []
        )) != nil)
        #expect(financeCategoryConflictMessage(APIError(
            kind: .server,
            statusCode: 404,
            code: "ADMIN_FINANCE_CATEGORY_NOT_FOUND",
            message: "not found",
            fieldViolations: []
        )) != nil)

        let repository = FinanceCategoriesFixtureRepository()
        let editor = AuthorizationContext(permissions: [.catalogsRead, .catalogsUpdate], globalRoles: ["admin"])
        let form = FinanceCategoryFormStore(
            financeCategory: fixtureFinanceCategory,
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
    }
}

private let fixtureFinanceCategory = FinanceCategory(
    id: 7,
    name: "Diezmos",
    description: "Ingresos locales",
    type: FinanceCategoryType.income.rawValue,
    icon: 5,
    isActive: true
)

private actor FinanceCategoriesFixtureRepository: FinanceCategoriesRepository {
    var listCalls = 0
    var updateCalls = 0
    var lastOriginal: FinanceCategoryDraft?

    func listFinanceCategories() async throws -> [FinanceCategory] {
        listCalls += 1
        [
            fixtureFinanceCategory,
            FinanceCategory(id: 8, name: "Gas", description: nil, type: 2, icon: 0, isActive: false)
        ]
    }

    func createFinanceCategory(_ draft: FinanceCategoryDraft) async throws -> FinanceCategory {
        FinanceCategory(
            id: 9,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            type: draft.type,
            icon: draft.icon ?? 0,
            isActive: draft.isActive
        )
    }

    func updateFinanceCategory(
        id: FinanceCategory.ID,
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) async throws -> FinanceCategory {
        updateCalls += 1
        lastOriginal = original
        return FinanceCategory(
            id: id,
            name: draft.name,
            description: draft.description.isEmpty ? nil : draft.description,
            type: draft.type,
            icon: draft.icon ?? 0,
            isActive: draft.isActive
        )
    }

    func deactivateFinanceCategory(id: FinanceCategory.ID) async throws -> FinanceCategory {
        FinanceCategory(id: id, name: fixtureFinanceCategory.name, description: fixtureFinanceCategory.description, type: fixtureFinanceCategory.type, icon: fixtureFinanceCategory.icon, isActive: false)
    }
}
