import Testing
@testable import SACDIAAdmin

@Suite("Validación de iglesias")
struct ChurchValidatorTests {
    @Test func requiresNameAndDistrict() {
        let issues = ChurchValidator.validate(ChurchDraft())

        #expect(issues.map(\.field).contains("name"))
        #expect(issues.map(\.field).contains("district_id"))
    }

    @Test func normalizesForThePublishedBackendRules() {
        let draft = ChurchValidator.normalized(
            ChurchDraft(
                name: "  Iglesia   Norte ",
                districtID: 21
            )
        )

        #expect(draft.name == "Iglesia Norte")
        #expect(draft.districtID == 21)
    }
}
