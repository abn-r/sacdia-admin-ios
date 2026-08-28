import Testing
@testable import SACDIAAdmin

@Suite("Estados de categorías de honores")
@MainActor
struct HonorCategoriesStoreTests {
    @Test func usesPublishedHonorPermissionsAndPageNavigation() async {
        let repository = HonorCategoriesFixtureRepository()
        let authorization = HonorCategoriesFixture.authorization(read: true)
        let store = HonorCategoriesListStore(
            repository: repository,
            authorization: authorization,
            networkAvailability: .online,
            limit: 20
        )

        store.searchText = "Naturaleza"
        await store.submitSearch()
        #expect(store.page == 1)
        #expect(store.total == 41)
        #expect(store.hasNextPage)
        #expect(await repository.lastSearch == "Naturaleza")

        await store.loadNextPage()
        #expect(store.page == 2)
        #expect(store.hasPreviousPage)
        #expect(await repository.lastPage == 2)
        #expect(store.honorCategories.first?.honorsCount == 4)
    }

    @Test func rejectsPermissionsWithoutEligibleGlobalRoleAndStopsOfflineMutation() async {
        let repository = HonorCategoriesFixtureRepository()
        let permissionOnly = AuthorizationContext(
            permissions: [
                Permission(rawValue: "honor_categories:read"),
                Permission(rawValue: "honor_categories:create"),
                Permission(rawValue: "honor_categories:update"),
                Permission(rawValue: "honor_categories:delete")
            ],
            globalRoles: ["director-lf"]
        )
        let store = HonorCategoriesListStore(
            repository: repository,
            authorization: permissionOnly,
            networkAvailability: .online
        )
        await store.load()
        #expect(!store.canRead)
        #expect(await repository.listCalls == 0)

        let editor = HonorCategoriesFixture.authorization(read: true, update: true)
        let form = HonorCategoryFormStore(
            honorCategory: HonorCategoriesFixture.item,
            repository: repository,
            authorization: editor,
            networkAvailability: .offline
        )
        form.draft.name = "Cambio"
        #expect(await form.save() == nil)
        #expect(await repository.updateCalls == 0)
        if case let .failed(error) = form.mutationState {
            #expect(error.kind == .network)
        } else {
            Issue.record("El formulario offline debe conservar el error de red.")
        }
    }

    @Test func skipsUnchangedNormalizedPatchAndMapsPublishedConflicts() async {
        let repository = HonorCategoriesFixtureRepository()
        let editor = HonorCategoriesFixture.authorization(read: true, update: true)
        let form = HonorCategoryFormStore(
            honorCategory: HonorCategoriesFixture.item,
            repository: repository,
            authorization: editor,
            networkAvailability: .online
        )
        form.draft.name = "  Naturaleza  "
        form.draft.description = "  Aire libre  "
        #expect(await form.save() == nil)
        #expect(form.mutationState == .succeeded)
        #expect(await repository.updateCalls == 0)

        for code in [
            "ADMIN_HONOR_CATEGORY_NAME_CONFLICT",
            "ADMIN_HONOR_CATEGORY_IN_USE",
            "ADMIN_HONOR_CATEGORY_NOT_FOUND"
        ] {
            #expect(honorCategoryConflictMessage(APIError(
                kind: .server,
                statusCode: code.contains("NOT_FOUND") ? 404 : 409,
                code: code,
                message: "error",
                fieldViolations: []
            )) != nil)
        }
    }

    @Test func preservesTheNewestPageWhenAnOlderLoadFinishesLater() async {
        let repository = HonorCategoriesStaleLoadRepository()
        let store = HonorCategoriesListStore(
            repository: repository,
            authorization: HonorCategoriesFixture.authorization(read: true),
            networkAvailability: .online
        )

        let staleLoad = Task { await store.load(page: 1) }
        try? await Task.sleep(for: .milliseconds(15))
        await store.load(page: 2)
        await staleLoad.value

        #expect(store.page == 2)
        #expect(store.honorCategories.map(\.id) == [2])
    }
}

private enum HonorCategoriesFixture {
    static let item = HonorCategory(
        id: 7,
        name: "Naturaleza",
        description: "Aire libre",
        icon: 5,
        isActive: true,
        honorsCount: 12
    )

    static func authorization(
        read: Bool = false,
        update: Bool = false
    ) -> AuthorizationContext {
        var permissions: Set<Permission> = []
        if read { permissions.insert(Permission(rawValue: "honor_categories:read")) }
        if update { permissions.insert(Permission(rawValue: "honor_categories:update")) }
        return AuthorizationContext(permissions: permissions, globalRoles: ["admin"])
    }
}

private actor HonorCategoriesFixtureRepository: HonorCategoriesRepository {
    var listCalls = 0
    var updateCalls = 0
    var lastPage = 0
    var lastSearch: String?

    func listHonorCategories(page: Int, limit: Int, search: String?) async throws -> HonorCategoryPage {
        listCalls += 1
        lastPage = page
        lastSearch = search
        return HonorCategoryPage(
            items: [HonorCategory(
                id: page,
                name: "Naturaleza",
                description: "Aire libre",
                icon: 5,
                isActive: true,
                honorsCount: 4
            )],
            total: 41,
            page: page,
            limit: limit
        )
    }

    func honorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        HonorCategoriesFixture.item
    }

    func createHonorCategory(_ draft: HonorCategoryDraft) async throws -> HonorCategory {
        HonorCategory(
            id: 9,
            name: draft.name,
            description: draft.description.nilIfEmpty,
            icon: draft.icon,
            isActive: draft.isActive,
            honorsCount: 0
        )
    }

    func updateHonorCategory(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) async throws -> HonorCategory {
        updateCalls += 1
        return HonorCategory(
            id: id,
            name: draft.name,
            description: draft.description.nilIfEmpty,
            icon: draft.icon,
            isActive: draft.isActive,
            honorsCount: 12
        )
    }

    func deactivateHonorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        HonorCategory(
            id: id,
            name: HonorCategoriesFixture.item.name,
            description: HonorCategoriesFixture.item.description,
            icon: HonorCategoriesFixture.item.icon,
            isActive: false,
            honorsCount: 12
        )
    }
}

private actor HonorCategoriesStaleLoadRepository: HonorCategoriesRepository {
    func listHonorCategories(page: Int, limit: Int, search: String?) async throws -> HonorCategoryPage {
        if page == 1 {
            try await Task.sleep(for: .milliseconds(80))
        }
        return HonorCategoryPage(
            items: [HonorCategory(
                id: page,
                name: "Página \(page)",
                description: nil,
                icon: nil,
                isActive: true,
                honorsCount: page
            )],
            total: 40,
            page: page,
            limit: limit
        )
    }

    func honorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        HonorCategoriesFixture.item
    }

    func createHonorCategory(_ draft: HonorCategoryDraft) async throws -> HonorCategory {
        HonorCategoriesFixture.item
    }

    func updateHonorCategory(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) async throws -> HonorCategory {
        HonorCategoriesFixture.item
    }

    func deactivateHonorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        HonorCategoriesFixture.item
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
