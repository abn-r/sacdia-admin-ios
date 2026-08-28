import Testing
@testable import SACDIAAdmin

@Suite("Validación de enfermedades")
struct DiseaseValidatorTests {
    @Test func requiresNameAndEnforcesPublishedMaximum() {
        let missing = DiseaseValidator.validate(DiseaseDraft())
        #expect(missing.map(\.field) == ["name"])

        let tooLong = DiseaseValidator.validate(
            DiseaseDraft(name: String(repeating: "a", count: 101))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesNameAndTrimsDescription() {
        let normalized = DiseaseValidator.normalized(
            DiseaseDraft(
                name: "  Asma   tutora ",
                description: "  Enfermedad respiratoria  "
            )
        )

        #expect(normalized.name == "Asma tutora")
        #expect(normalized.description == "Enfermedad respiratoria")
    }
}
