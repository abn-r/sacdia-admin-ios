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

    @Test func showsReviewsOnlyForThePublishedReviewRoles() {
        let coordinator = AuthorizationContext(permissions: [], globalRoles: ["coordinator"])
        let countriesReader = AuthorizationContext(permissions: [.countriesRead])

        #expect(AppRoute.visible(for: coordinator) == [.dashboard, .reviews])
        #expect(AppRoute.visible(for: countriesReader) == [.dashboard, .management])
    }
}
