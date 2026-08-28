import Testing
@testable import SACDIAAdmin

@Suite("Validación de tipos de relación")
struct RelationshipTypeValidatorTests {
    @Test func requiresNameAndEnforcesPublishedMaximum() {
        let missing = RelationshipTypeValidator.validate(RelationshipTypeDraft())
        #expect(missing.map(\.field) == ["name"])

        let tooLong = RelationshipTypeValidator.validate(
            RelationshipTypeDraft(name: String(repeating: "a", count: 51))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesNameAndTrimsDescription() {
        let normalized = RelationshipTypeValidator.normalized(
            RelationshipTypeDraft(
                name: "  Madre   tutora ",
                description: "  Relación principal  "
            )
        )

        #expect(normalized.name == "Madre tutora")
        #expect(normalized.description == "Relación principal")
    }
}
