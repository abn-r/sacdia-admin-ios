import Testing
@testable import SACDIAAdmin

@Suite("Validación de países")
struct CountryValidatorTests {
    @Test func requiresNameAndAbbreviation() {
        let issues = CountryValidator.validate(CountryDraft())
        #expect(issues.map(\.field).contains("name"))
        #expect(issues.map(\.field).contains("abbreviation"))
    }

    @Test func normalizesForThePublishedBackendRules() {
        let draft = CountryValidator.normalized(CountryDraft(name: "  México   Norte ", abbreviation: " mx "))
        #expect(draft.name == "México Norte")
        #expect(draft.abbreviation == "MX")
    }
}
