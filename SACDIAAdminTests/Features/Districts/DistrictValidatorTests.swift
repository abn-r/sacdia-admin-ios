import Testing
@testable import SACDIAAdmin

@Suite("Validación de distritos")
struct DistrictValidatorTests {
    @Test func requiresNameAndLocalField() {
        let issues = DistrictValidator.validate(DistrictDraft())

        #expect(issues.map(\.field).contains("name"))
        #expect(issues.map(\.field).contains("local_field_id"))
    }

    @Test func normalizesForThePublishedBackendRules() {
        let draft = DistrictValidator.normalized(
            DistrictDraft(
                name: "  Distrito   Norte ",
                localFieldID: 12
            )
        )

        #expect(draft.name == "Distrito Norte")
        #expect(draft.localFieldID == 12)
    }
}
