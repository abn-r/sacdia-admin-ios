import XCTest

@MainActor
final class CountriesAccessibilityUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testCountriesCRUDValidationAndDirtyFormContracts() {
        let app = UITestFixtureLaunch.launch(.shell)
        openCountries(in: app)

        XCTAssertTrue(app.fixtureElement("countries-row-1").waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["countries-add"].exists)
        app.buttons["countries-add"].tap()

        let name = app.textFields["countries-form-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 2))
        app.buttons["countries-form-save"].tap()
        let nameError = app.fixtureElement("field-error-name")
        XCTAssertTrue(nameError.waitForExistence(timeout: 2))
        XCTAssertEqual(nameError.label, "Error: El nombre es obligatorio.")

        name.tap()
        name.typeText("Nuevo país de prueba")
        let abbreviation = app.textFields["countries-form-abbreviation"]
        abbreviation.tap()
        abbreviation.typeText("NP")
        app.buttons["countries-form-cancel"].tap()
        let discardChanges = app.buttons["countries-dirty-discard"].firstMatch
        XCTAssertTrue(discardChanges.waitForExistence(timeout: 2))
        discardChanges.tap()

        XCTAssertTrue(name.waitForNonExistence(timeout: 2))
        let addCountry = app.buttons["countries-add"]
        XCTAssertTrue(addCountry.waitForExistence(timeout: 2))
        addCountry.tap()
        let newName = app.textFields["countries-form-name"]
        XCTAssertTrue(newName.waitForExistence(timeout: 2))
        newName.tap()
        newName.typeText("Nuevo país de prueba")
        app.textFields["countries-form-abbreviation"].tap()
        app.textFields["countries-form-abbreviation"].typeText("NP")
        app.buttons["countries-form-save"].tap()
        XCTAssertTrue(app.staticTexts["Nuevo país de prueba"].waitForExistence(timeout: 3))
    }

    func testCountriesUpdateAndDeactivateExposeStableDetailAndConfirmationContracts() {
        let app = UITestFixtureLaunch.launch(.shell)
        openCountries(in: app)

        let row = app.fixtureElement("countries-row-1")
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
        XCTAssertTrue(app.fixtureElement("countries-detail-1").waitForExistence(timeout: 3))

        app.buttons["countries-edit"].tap()
        let name = app.textFields["countries-form-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 2))
        name.tap()
        name.typeText(" actualizado")
        app.buttons["countries-form-save"].tap()
        XCTAssertTrue(app.fixtureElement("countries-detail-1").waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["País de prueba actualizado"].waitForExistence(timeout: 3))

        var deactivate = app.buttons["countries-deactivate"].firstMatch
        if !deactivate.exists {
            let overflow = app.buttons["OverflowBarButtonItem"].firstMatch
            XCTAssertTrue(overflow.waitForExistence(timeout: 2))
            overflow.tap()
            deactivate = app.buttons["Desactivar"].firstMatch
        }
        XCTAssertTrue(deactivate.waitForExistence(timeout: 2))
        deactivate.tap()
        let confirmDeactivation = app.buttons["countries-confirm-deactivate"].firstMatch
        XCTAssertTrue(confirmDeactivation.waitForExistence(timeout: 2))
        confirmDeactivation.tap()
        let inactiveStatus = app.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", "Estado: inactivo"))
            .firstMatch
        XCTAssertTrue(inactiveStatus.waitForExistence(timeout: 3))
    }

    func testOfflineCachedCountriesAreVisibleAndReadOnly() {
        let app = UITestFixtureLaunch.launch(.countriesOffline)
        openCountries(in: app)

        XCTAssertTrue(app.staticTexts["countries-offline-cached"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["countries-offline-cached"].label, "Mostrando datos guardados, solo lectura.")
        XCTAssertTrue(app.fixtureElement("countries-row-1").exists)
        XCTAssertFalse(app.buttons["countries-add"].isEnabled)
    }

    private func openCountries(in app: XCUIApplication) {
        let managementTab = app.buttons["Gestión"].firstMatch
        XCTAssertTrue(managementTab.waitForExistence(timeout: 3))
        managementTab.tap()
        if app.fixtureElement("countries-row-1").waitForExistence(timeout: 3) {
            return
        }
        let module = app.fixtureElement("countries-module")
        if module.waitForExistence(timeout: 3) {
            module.tap()
        } else {
            let countriesCell = app.cells.containing(.staticText, identifier: "Países").firstMatch
            XCTAssertTrue(
                countriesCell.waitForExistence(timeout: 3),
                app.debugDescription
            )
            countriesCell.tap()
        }
    }

}
