import Testing
@testable import SACDIAAdmin

@Suite("Validación de tipos de evento de camporee")
struct CamporeeEventTypeValidatorTests {
    @Test func validatesPublishedCodeNameAndDisplayOrderBounds() {
        let missing = CamporeeEventTypeValidator.validate(CamporeeEventTypeDraft())
        #expect(missing.map(\.field) == ["code", "name"])

        let invalid = CamporeeEventTypeValidator.validate(CamporeeEventTypeDraft(
            code: String(repeating: "c", count: 41),
            name: String(repeating: "n", count: 101),
            displayOrder: -1
        ))
        #expect(invalid.map(\.field) == ["code", "name", "displayOrder"])

        let largeOrder = CamporeeEventTypeValidator.validate(CamporeeEventTypeDraft(
            code: "spiritual",
            name: "Espiritual",
            displayOrder: 1_000
        ))
        #expect(!largeOrder.contains { $0.field == "displayOrder" })
    }

    @Test func normalizesCodeNameDescriptionAndTranslations() {
        var draft = CamporeeEventTypeDraft(
            code: "  SPIRITUAL  ",
            name: "  Evento   espiritual ",
            description: "  Devocional  "
        )
        draft.translations[1].name = "  Spiritual   event "
        let normalized = CamporeeEventTypeValidator.normalized(draft)

        #expect(normalized.code == "spiritual")
        #expect(normalized.name == "Evento espiritual")
        #expect(normalized.description == "Devocional")
        #expect(normalized.translations[1].name == "Spiritual event")
    }
}
