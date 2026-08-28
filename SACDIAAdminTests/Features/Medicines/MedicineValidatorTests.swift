import Testing
@testable import SACDIAAdmin

@Suite("Validación de medicamentos")
struct MedicineValidatorTests {
    @Test func requiresNameAndEnforcesPublishedMaximum() {
        let missing = MedicineValidator.validate(MedicineDraft())
        #expect(missing.map(\.field) == ["name"])

        let tooLong = MedicineValidator.validate(
            MedicineDraft(name: String(repeating: "a", count: 101))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesNameAndTrimsDescription() {
        let normalized = MedicineValidator.normalized(
            MedicineDraft(
                name: "  Ibuprofeno   tutora ",
                description: "  Antiinflamatorio  "
            )
        )

        #expect(normalized.name == "Ibuprofeno tutora")
        #expect(normalized.description == "Antiinflamatorio")
    }
}
