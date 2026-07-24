import XCTest

@MainActor
final class EvidenceReviewAccessibilityUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testApprovalRequiresConfirmationAndDoesNotOptimisticallyRemoveTheRow() {
        let app = launchReviews()
        let row = app.fixtureElement("evidence-review-row-class-101")
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()

        XCTAssertTrue(app.buttons["evidence-review-mark-evidence-presented"].waitForExistence(timeout: 3))
        app.buttons["evidence-review-mark-evidence-presented"].tap()
        app.buttons["evidence-review-approve"].tap()
        XCTAssertTrue(app.textFields["evidence-review-approval-comments"].waitForExistence(timeout: 2))
        app.buttons["Continuar con aprobación"].tap()

        let confirmDecision = app.buttons["evidence-review-confirm-decision"].firstMatch
        XCTAssertTrue(confirmDecision.waitForExistence(timeout: 2))
        XCTAssertFalse(app.fixtureElement("evidence-review-decision-result").exists)
        confirmDecision.tap()
        XCTAssertTrue(app.fixtureElement("evidence-review-decision-result").waitForExistence(timeout: 3))
    }

    func testRejectionAndHistoryExposeAccessibleContracts() {
        let app = launchReviews()
        let row = app.fixtureElement("evidence-review-row-class-101")
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()

        XCTAssertTrue(app.staticTexts["Historial"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Evidencia enviada."].exists)
        app.buttons["evidence-review-mark-evidence-presented"].tap()
        app.buttons["evidence-review-reject"].tap()
        let reason = app.textFields["evidence-review-rejection-reason"]
        XCTAssertTrue(reason.waitForExistence(timeout: 2))
        reason.tap()
        reason.typeText("Falta una evidencia de prueba")
        app.buttons["Continuar con rechazo"].tap()
        let confirmDecision = app.buttons["evidence-review-confirm-decision"].firstMatch
        XCTAssertTrue(confirmDecision.waitForExistence(timeout: 2))
        confirmDecision.tap()
        XCTAssertTrue(app.fixtureElement("evidence-review-decision-result").waitForExistence(timeout: 3))
    }

    private func launchReviews() -> XCUIApplication {
        let app = UITestFixtureLaunch.launch(.reviews)
        let reviewsTab = app.buttons["Revisiones"].firstMatch
        XCTAssertTrue(reviewsTab.waitForExistence(timeout: 3))
        reviewsTab.tap()
        return app
    }
}
