import Testing
@testable import SACDIAAdmin

@Suite("Validación de campos locales")
struct LocalFieldValidatorTests {
    @Test func requiresIdentityAndUnion() {
        let issues = LocalFieldValidator.validate(LocalFieldDraft())

        #expect(issues.map(\.field).contains("name"))
        #expect(issues.map(\.field).contains("abbreviation"))
        #expect(issues.map(\.field).contains("union_id"))
    }

    @Test func normalizesForThePublishedBackendRules() {
        let draft = LocalFieldValidator.normalized(
            LocalFieldDraft(
                name: "  Campo   Norte ",
                abbreviation: " cn ",
                unionID: 7
            )
        )

        #expect(draft.name == "Campo Norte")
        #expect(draft.abbreviation == "CN")
        #expect(draft.unionID == 7)
    }
}
