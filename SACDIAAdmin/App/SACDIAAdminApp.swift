import SwiftUI

@main
@MainActor
struct SACDIAAdminApp: App {
    var body: some Scene {
        WindowGroup {
            if let fixture = UITestFixtureBootstrap.configurationIfTrusted() {
                UITestFixtureRoot(configuration: fixture)
            } else {
                AppRootView(configuration: .main)
            }
        }
    }
}

@MainActor
private struct UITestFixtureRoot: View {
    let configuration: UITestFixtureConfiguration

    @ViewBuilder
    var body: some View {
        ZStack {
            Group {
                if let dynamicTypeSize = configuration.dynamicTypeSize,
                   let reduceMotion = configuration.reduceMotion {
                    AppRootView(container: configuration.container)
                        .environment(\.dynamicTypeSize, dynamicTypeSize)
                        .transaction { transaction in
                            if reduceMotion {
                                transaction.animation = nil
                            }
                        }
                } else if let dynamicTypeSize = configuration.dynamicTypeSize {
                    AppRootView(container: configuration.container)
                        .environment(\.dynamicTypeSize, dynamicTypeSize)
                } else if let reduceMotion = configuration.reduceMotion {
                    AppRootView(container: configuration.container)
                        .transaction { transaction in
                            if reduceMotion {
                                transaction.animation = nil
                            }
                        }
                } else {
                    AppRootView(container: configuration.container)
                }
            }

            Text("Fixture de pruebas activa")
                .font(.caption2)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .accessibilityIdentifier("ui-fixture-active")
                .allowsHitTesting(false)
        }
    }
}
