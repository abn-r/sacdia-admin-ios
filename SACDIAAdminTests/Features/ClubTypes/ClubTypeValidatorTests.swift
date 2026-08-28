import Testing
@testable import SACDIAAdmin

@Suite("Validación de tipos de club")
struct ClubTypeValidatorTests {
    @Test func requiresNameAndLimitsLength() {
        #expect(ClubTypeValidator.validate(ClubTypeDraft()).map(\.field).contains("name"))
        #expect(
            ClubTypeValidator.validate(
                ClubTypeDraft(name: String(repeating: "a", count: 51))
            ).map(\.field).contains("name")
        )
    }

    @Test func normalizesWhitespaceForThePublishedBackendRules() {
        let draft = ClubTypeValidator.normalized(
            ClubTypeDraft(name: "  Guías   Mayores ")
        )

        #expect(draft.name == "Guías Mayores")
    }
}
