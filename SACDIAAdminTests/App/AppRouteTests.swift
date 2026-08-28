import Testing
@testable import SACDIAAdmin

@Suite("Rutas principales")
struct AppRouteTests {
    @Test func providesThreeStablePrimaryRoutes() {
        #expect(AppRoute.allCases == [.dashboard, .reviews, .management])
    }

    @Test func keepsManagementRouteIndependentFromModulePermissions() {
        #expect(AppRoute.management.title == "Gestión")
    }

    @Test @MainActor func requiresAnAuthorizedSessionBeforeShowingTheShell() {
        let session = AppSession()
        #expect(session.isAuthorized == false)
        session.establishAuthorizedSession(AuthorizationContext(permissions: [.countriesRead]))
        #expect(session.isAuthorized == true)
        session.signOut()
        #expect(session.isAuthorized == false)
    }

    @Test @MainActor func opensTheShellWithNoPermissionsWhileFilteringTabsIndependently() {
        let session = AppSession()
        session.establishAuthorizedSession(.unavailable)

        #expect(session.isAuthorized)
        #expect(session.visibleRoutes == [.dashboard])
    }

    @Test func requiresGlobalAdminForDedicatedReferenceCatalogPermissions() {
        let permissionOnly = AuthorizationContext(permissions: [.camporeeEventTypesRead])
        let admin = AuthorizationContext(
            permissions: [.camporeeEventTypesRead],
            globalRoles: ["admin"]
        )
        let superAdmin = AuthorizationContext(
            permissions: [.honorCategoriesRead],
            globalRoles: ["super-admin"]
        )

        #expect(AppRoute.visible(for: permissionOnly) == [.dashboard])
        #expect(AppRoute.visible(for: admin) == [.dashboard, .management])
        #expect(AppRoute.visible(for: superAdmin) == [.dashboard, .management])
    }

    @Test func showsReviewsOnlyForThePublishedReviewRoles() {
        let coordinator = AuthorizationContext(permissions: [], globalRoles: ["coordinator"])
        let countriesReader = AuthorizationContext(permissions: [.countriesRead])
        let unionsReader = AuthorizationContext(permissions: [.unionsRead])
        let localFieldsReader = AuthorizationContext(
            permissions: [.localFieldsRead]
        )
        let districtsReader = AuthorizationContext(
            permissions: [.districtsRead]
        )
        let churchesReader = AuthorizationContext(
            permissions: [.churchesRead]
        )
        let catalogsReader = AuthorizationContext(
            permissions: [.catalogsRead],
            globalRoles: ["admin"]
        )
        let catalogsCapabilityOnly = AuthorizationContext(
            permissions: [.catalogsRead]
        )

        #expect(AppRoute.visible(for: coordinator) == [.dashboard, .reviews])
        #expect(AppRoute.visible(for: countriesReader) == [.dashboard, .management])
        #expect(AppRoute.visible(for: unionsReader) == [.dashboard, .management])
        #expect(
            AppRoute.visible(for: localFieldsReader)
                == [.dashboard, .management]
        )
        #expect(
            AppRoute.visible(for: districtsReader)
                == [.dashboard, .management]
        )
        #expect(
            AppRoute.visible(for: churchesReader)
                == [.dashboard, .management]
        )
        #expect(
            AppRoute.visible(for: catalogsReader)
                == [.dashboard, .management]
        )
        #expect(AppRoute.visible(for: catalogsCapabilityOnly) == [.dashboard])
    }
}
