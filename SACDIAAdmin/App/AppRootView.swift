import SwiftUI

struct AppRootView: View {
    @State private var container: AppContainer

    init(configuration: AppConfiguration = .main) {
        _container = State(initialValue: AppContainer(baseURL: configuration.apiBaseURL))
    }

    init(container: AppContainer) {
        _container = State(initialValue: container)
    }

    var body: some View {
        Group {
            if container.isRestoringSession {
                VStack(spacing: DesignTokens.Spacing.large) {
                    SacdiaBrandMark(compact: true)
                    ProgressView("Restaurando sesión")
                        .tint(Color.sacdiaCoral)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.sacdiaCanvas)
                .task {
                    await container.restoreExistingSession()
                }
            } else if container.session.isAuthorized {
                AppShellView(container: container)
            } else {
                NavigationStack {
                    VStack(spacing: 0) {
                        if let cleanupIssue = container.sessionCleanupIssue {
                            SessionCleanupWarning(issue: cleanupIssue) {
                                Task { await container.retrySessionCleanup() }
                            }
                        }
                        LoginView(
                            store: LoginStore(repository: container.authenticationRepository),
                            passwordRecoveryRepository: container.passwordRecoveryRepository
                        ) { authenticatedSession in
                            Task {
                                await container.bootstrapAuthenticatedSession(
                                    userID: authenticatedSession.userID,
                                    authorization: authenticatedSession.authorization
                                )
                            }
                        }
                    }
                }
            }
        }
        .tint(Color.sacdiaCoral)
        .onChange(of: container.session.authenticationExpirationRequested) { _, requested in
            guard requested else { return }
            Task { await container.signOut() }
        }
    }
}

#Preview {
    AppRootView()
}

private struct SessionCleanupWarning: View {
    let issue: SessionCleanupIssue
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(issue.message)
                .font(.footnote)
            Button("Reintentar limpieza local", action: retry)
                .frame(minHeight: 44)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DesignTokens.Spacing.medium)
        .background(Color.sacdiaYellow.opacity(0.2), in: .rect(cornerRadius: DesignTokens.Radius.control))
        .overlay {
            RoundedRectangle(cornerRadius: DesignTokens.Radius.control)
                .stroke(Color.sacdiaYellow.opacity(0.55))
        }
        .padding(.horizontal)
        .accessibilityElement(children: .combine)
    }
}
