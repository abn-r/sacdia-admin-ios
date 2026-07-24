import Foundation
import XCTest

enum UITestFixtureScenario: String {
    case signedOut = "signed-out"
    case shell
    case countriesOffline = "countries-offline"
    case reviews
}

enum UITestFixtureAccessibility {
    case standard
    case accessibilityLargeWithReduceMotion

    fileprivate var environment: [String: String] {
        switch self {
        case .standard:
            [:]
        case .accessibilityLargeWithReduceMotion:
            [
                "SACDIA_UI_DYNAMIC_TYPE": "accessibility5",
                "SACDIA_UI_REDUCE_MOTION": "1"
            ]
        }
    }
}

enum UITestFixtureLaunch {
    @MainActor
    static func launch(
        _ scenario: UITestFixtureScenario,
        accessibility: UITestFixtureAccessibility = .standard,
        file: StaticString = #filePath,
        line: UInt = #line
    ) -> XCUIApplication {
        let app = XCUIApplication()
        let session = UUID().uuidString

        app.launchArguments = [
            "-ui-fixture", scenario.rawValue,
            "-ui-fixture-session", session
        ]
        app.launchEnvironment = [
            "SACDIA_UI_TEST_SESSION": session
        ].merging(accessibility.environment) { _, replacement in replacement }
        app.launch()
        XCTAssertTrue(
            app.fixtureElement("ui-fixture-active").waitForExistence(timeout: 5),
            "La app no activó el fixture DEBUG solicitado.",
            file: file,
            line: line
        )
        return app
    }
}

extension XCUIApplication {
    func fixtureElement(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }
}
