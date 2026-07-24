import XCTest

@MainActor
final class AuthenticationAccessibilityUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testLoginAndRecoveryExposeAccessibleContracts() {
        let app = UITestFixtureLaunch.launch(.signedOut)

        XCTAssertTrue(app.textFields["login.email"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.secureTextFields["login.password"].exists)
        XCTAssertTrue(app.buttons["login.submit"].exists)

        app.buttons["login.submit"].tap()
        XCTAssertTrue(app.fixtureElement("login.error").waitForExistence(timeout: 2))

        app.buttons["login.password-recovery"].tap()
        XCTAssertTrue(app.textFields["password-recovery.email"].waitForExistence(timeout: 2))
        app.textFields["password-recovery.email"].tap()
        app.textFields["password-recovery.email"].typeText("ui-fixture@example.invalid")
        app.buttons["password-recovery.submit"].tap()

        XCTAssertTrue(app.staticTexts["password-recovery.confirmation"].waitForExistence(timeout: 2))
        XCTAssertEqual(
            app.staticTexts["password-recovery.confirmation"].label,
            "Confirmación: Si existe una cuenta con ese correo, recibirás instrucciones para restablecer la contraseña."
        )
    }
}
