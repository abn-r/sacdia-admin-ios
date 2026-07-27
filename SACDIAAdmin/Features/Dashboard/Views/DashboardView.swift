import SwiftUI

struct DashboardView: View {
    let container: AppContainer

    var body: some View {
        @Bindable var session = container.session
        let availableRoutes = session.visibleRoutes.filter { $0 != .dashboard }

        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xLarge) {
                DashboardHeroView(
                    isOnline: session.networkAvailability == .online,
                    availableModuleCount: availableRoutes.count
                )

                VStack(alignment: .leading, spacing: DesignTokens.Spacing.medium) {
                    Text("Accesos disponibles")
                        .font(.title2.bold())
                        .foregroundStyle(Color.sacdiaTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Tus permisos determinan qué operaciones puedes consultar y ejecutar.")
                        .foregroundStyle(Color.sacdiaTextSecondary)
                }

                if availableRoutes.isEmpty {
                    ContentUnavailableView(
                        "Sin operaciones asignadas",
                        systemImage: "lock.shield",
                        description: Text("Tu sesión está activa, pero no tiene módulos administrativos disponibles.")
                    )
                } else {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 250, maximum: 360), spacing: DesignTokens.Spacing.large)],
                        spacing: DesignTokens.Spacing.large
                    ) {
                        ForEach(availableRoutes) { route in
                            DashboardCapabilityCard(
                                route: route,
                                description: routeDescription(route),
                                accent: routeAccent(route)
                            ) {
                                session.selectedRoute = route
                            }
                        }
                    }
                }

                SacdiaSurface {
                    Label {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xSmall) {
                            Text("Permisos sincronizados")
                                .font(.headline)
                                .foregroundStyle(Color.sacdiaTextPrimary)
                            Text("La aplicación usa los permisos efectivos publicados por el backend.")
                                .font(.subheadline)
                                .foregroundStyle(Color.sacdiaTextSecondary)
                        }
                    } icon: {
                        Image(systemName: "checkmark.shield.fill")
                            .foregroundStyle(Color.sacdiaGreen)
                    }
                }
            }
            .frame(maxWidth: DesignTokens.contentMaxWidth)
            .frame(maxWidth: .infinity)
            .padding(DesignTokens.screenMargin)
        }
        .background(Color.sacdiaCanvas)
        .navigationTitle("Resumen")
    }

    private func routeDescription(_ route: AppRoute) -> LocalizedStringKey {
        switch route {
        case .dashboard:
            "Consulta el estado operativo."
        case .reviews:
            "Valida evidencias, historial y decisiones pendientes."
        case .management:
            "Administra catálogos y configuraciones autorizadas."
        }
    }

    private func routeAccent(_ route: AppRoute) -> Color {
        switch route {
        case .dashboard: .sacdiaNavy
        case .reviews: .sacdiaYellow
        case .management: .sacdiaGreen
        }
    }
}
