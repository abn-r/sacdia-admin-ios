import Testing
@testable import SACDIAAdmin

@Suite("Validación de uniones")
struct UnionValidatorTests {
    @Test func requiresIdentityAndInstitutionalParents() {
        let issues = UnionValidator.validate(UnionDraft())
        #expect(issues.map(\.field).contains("name"))
        #expect(issues.map(\.field).contains("abbreviation"))
        #expect(issues.map(\.field).contains("country_id"))
        #expect(issues.map(\.field).contains("division_id"))
    }

    @Test func normalizesForThePublishedBackendRules() {
        let draft = UnionValidator.normalized(
            UnionDraft(
                name: "  Unión   Mexicana ",
                abbreviation: " umn ",
                countryID: 1,
                divisionID: 2
            )
        )
        #expect(draft.name == "Unión Mexicana")
        #expect(draft.abbreviation == "UMN")
        #expect(draft.countryID == 1)
        #expect(draft.divisionID == 2)
    }
}
