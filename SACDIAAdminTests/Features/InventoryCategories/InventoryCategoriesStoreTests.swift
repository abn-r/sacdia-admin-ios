import Testing
@testable import SACDIAAdmin

@Suite("Estados de categorías de inventario")
@MainActor
struct InventoryCategoriesStoreTests {
    @Test func filtersListAndRequiresGlobalRoleAndCatalogPermissions() async {
        let repository = InventoryCategoriesFixtureRepository()
        let readOnly = AuthorizationContext(permissions: [.catalogsRead], globalRoles: ["admin"])
        let store = InventoryCategoriesListStore(
            repository: repository,
            authorization: readOnly,
            networkAvailability: .online
        )
        await store.load()
        store.query = ListQuery(text: "equip")

        #expect(store.filteredInventoryCategories.map(\.id) == [fixtureInventoryCategory.id])
        #expect(!store.canCreate)
        #expect(!store.canUpdate)
        #expect(!store.canDeactivate)

        let wrongRole = InventoryCategoriesListStore(
            repository: repository,
            authorization: AuthorizationContext(
                permissions: [.catalogsRead, .catalogsCreate, .catalogsUpdate, .catalogsDelete],
                globalRoles: ["director-lf"]
            ),
            networkAvailability: .online
        )
        await wrongRole.load()
        #expect(!wrongRole.canRead)
    }

    @Test func treatsNormalizedNoOpAsSuccessfulAndPreventsOfflineMutation() async {
        let repository = InventoryCategoriesFixtureRepository()
        let editor = AuthorizationContext(permissions: [.catalogsRead, .catalogsUpdate], globalRoles: ["admin"])
        let form = InventoryCategoryFormStore(
            inventoryCategory: fixtureInventoryCategory,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Equipamiento  "

        #expect(await form.save())
        #expect(await repository.updateCalls == 0)
        #expect(form.mutationState == .succeeded)

        form.synchronize(authorization: editor, networkAvailability: .offline)
        form.draft.name = "Cambio de red"
        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 0)
    }

    @Test func mapsNotFoundAndNameConflict() {
        #expect(inventoryCategoryConflictMessage(APIError(
            kind: .server, statusCode: 404, code: "ADMIN_INVENTORY_CATEGORY_NOT_FOUND", message: "not found", fieldViolations: []
        )) != nil)
        #expect(inventoryCategoryConflictMessage(APIError(
            kind: .server, statusCode: 409, code: "ADMIN_INVENTORY_CATEGORY_NAME_CONFLICT", message: "conflict", fieldViolations: []
        )) != nil)
    }
}

private let fixtureInventoryCategory = InventoryCategory(
    id: 7, name: "Equipamiento", icon: 5, isActive: true
)

private actor InventoryCategoriesFixtureRepository: InventoryCategoriesRepository {
    var updateCalls = 0

    func listInventoryCategories() async throws -> [InventoryCategory] {
        [fixtureInventoryCategory, InventoryCategory(id: 8, name: "Papelería", icon: 0, isActive: false)]
    }
    func createInventoryCategory(_ draft: InventoryCategoryDraft) async throws -> InventoryCategory {
        InventoryCategory(id: 9, name: draft.name, icon: draft.icon ?? 0, isActive: draft.isActive)
    }
    func updateInventoryCategory(id: InventoryCategory.ID, draft: InventoryCategoryDraft, original: InventoryCategoryDraft) async throws -> InventoryCategory {
        updateCalls += 1
        return InventoryCategory(id: id, name: draft.name, icon: draft.icon ?? 0, isActive: draft.isActive)
    }
    func deactivateInventoryCategory(id: InventoryCategory.ID) async throws -> InventoryCategory {
        InventoryCategory(id: id, name: fixtureInventoryCategory.name, icon: fixtureInventoryCategory.icon, isActive: false)
    }
}

@MainActor
extension InventoryCategoriesStoreTests {
    @Test func rejectsNonNumericIconWithoutClearingTheExistingValue() async {
        let repository = InventoryCategoriesFixtureRepository()
        let editor = AuthorizationContext(permissions: [.catalogsRead, .catalogsUpdate], globalRoles: ["admin"])
        let form = InventoryCategoryFormStore(
            inventoryCategory: fixtureInventoryCategory,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )

        form.updateIconText("five")

        #expect(form.draft.icon == 5)
        #expect(form.issue(for: "icon") != nil)
        #expect(!(await form.save()))
        #expect(await repository.updateCalls == 0)
    }
}
