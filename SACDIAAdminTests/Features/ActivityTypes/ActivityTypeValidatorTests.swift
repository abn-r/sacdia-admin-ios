import Testing
@testable import SACDIAAdmin

@Suite("Validación de tipos de actividad")
struct ActivityTypeValidatorTests {
    @Test func requiresCodeAndNameAndEnforcesPublishedMaximums() {
        let missing = ActivityTypeValidator.validate(ActivityTypeDraft())
        #expect(missing.map(\.field) == ["code", "name"])

        let tooLong = ActivityTypeValidator.validate(ActivityTypeDraft(
            code: String(repeating: "a", count: 51),
            name: String(repeating: "a", count: 101)
        ))
        #expect(tooLong.map(\.field) == ["code", "name"])
    }

    @Test func normalizesNameAndTrimsDescription() {
        let normalized = ActivityTypeValidator.normalized(
            ActivityTypeDraft(
                code: "  culto  ",
                name: "  Ibuprofeno   tutora ",
                description: "  Antiinflamatorio  "
            )
        )

        #expect(normalized.code == "CULTO")
        #expect(normalized.name == "Ibuprofeno tutora")
        #expect(normalized.description == "Antiinflamatorio")
    }
}
