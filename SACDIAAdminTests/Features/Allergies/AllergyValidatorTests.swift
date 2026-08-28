import Testing
@testable import SACDIAAdmin

@Suite("Validación de alergias")
struct AllergyValidatorTests {
    @Test func requiresNameAndEnforcesPublishedMaximum() {
        let missing = AllergyValidator.validate(AllergyDraft())
        #expect(missing.map(\.field) == ["name"])

        let tooLong = AllergyValidator.validate(
            AllergyDraft(name: String(repeating: "a", count: 101))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesNameAndTrimsDescription() {
        let normalized = AllergyValidator.normalized(
            AllergyDraft(
                name: "  Polen   tutora ",
                description: "  Descripción de prueba  "
            )
        )

        #expect(normalized.name == "Polen tutora")
        #expect(normalized.description == "Descripción de prueba")
    }
}
