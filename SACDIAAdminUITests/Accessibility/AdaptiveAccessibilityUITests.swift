import XCTest

@MainActor
final class AdaptiveAccessibilityUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testAdaptiveShellKeepsRoutesDiscoverableOnCompactAndRegularDevices() {
        let app = UITestFixtureLaunch.launch(.shell)

        XCTAssertTrue(app.fixtureElement("shell-dashboard").waitForExistence(timeout: 3))
        XCTAssertTrue(app.tabBars.buttons["Revisiones"].exists || app.buttons["Revisiones"].exists)
        XCTAssertTrue(app.tabBars.buttons["Gestión"].exists || app.buttons["Gestión"].exists)
    }

    func testDynamicTypeVoiceOverAndReduceMotionContractsRemainReachable() {
        let app = UITestFixtureLaunch.launch(
            .reviews,
            accessibility: .accessibilityLargeWithReduceMotion
        )

        let reviewsTab = app.buttons["Revisiones"].firstMatch
        XCTAssertTrue(reviewsTab.waitForExistence(timeout: 3))
        reviewsTab.tap()
        XCTAssertTrue(app.fixtureElement("evidence-review-queue").waitForExistence(timeout: 3))
        XCTAssertTrue(app.fixtureElement("evidence-review-row-class-101").exists)
    }
}
