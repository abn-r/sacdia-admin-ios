import SwiftUI

struct AppShellView: View {
    let container: AppContainer

    var body: some View {
        @Bindable var session = container.session

        Group {
            if session.isAuthorized {
                TabView(selection: $session.selectedRoute) {
                    Tab(AppRoute.dashboard.title, systemImage: AppRoute.dashboard.symbolName, value: .dashboard) {
                        NavigationStack {
                            DashboardView(container: container)
                                .accessibilityIdentifier("shell-dashboard")
                        }
                    }
                    if session.visibleRoutes.contains(.reviews) {
                        Tab(AppRoute.reviews.title, systemImage: AppRoute.reviews.symbolName, value: .reviews) {
                            ReviewQueueView(container: container)
                                .accessibilityIdentifier("shell-reviews")
                        }
                    }
                    if session.visibleRoutes.contains(.management) {
                        Tab(AppRoute.management.title, systemImage: AppRoute.management.symbolName, value: .management) {
                            ManagementHomeView(container: container)
                                .accessibilityIdentifier("shell-management")
                        }
                    }
                }
                .tabViewStyle(.sidebarAdaptable)
                .tint(Color.sacdiaCoral)
                .onChange(of: session.authorization) { _, _ in
                    session.normalizeSelectedRoute()
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right") {
                            Task { await container.signOut() }
                        }
                        .accessibilityHint("Cierra la sesión local y elimina los datos protegidos guardados por la aplicación.")
                    }
                }
            } else {
                NavigationStack { LoginView(passwordRecoveryRepository: container.passwordRecoveryRepository) }
            }
        }
    }
}
