import Testing
@testable import SACDIAAdmin

@Suite("Validación de categorías financieras")
struct FinanceCategoryValidatorTests {
    @Test func requiresNameRecognizedTypeAndNonNegativeIcon() {
        let missing = FinanceCategoryValidator.validate(FinanceCategoryDraft(name: "", type: 3, icon: -1))
        #expect(missing.map(\.field) == ["name", "type", "icon"])

        let tooLong = FinanceCategoryValidator.validate(FinanceCategoryDraft(
            name: String(repeating: "a", count: 101)
        ))
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesFieldsAndUsesTheInactivePublishedDefault() {
        let normalized = FinanceCategoryValidator.normalized(
            FinanceCategoryDraft(
                name: "  Diezmos   locales ",
                description: "  Ingresos  ",
                type: FinanceCategoryType.income.rawValue
            )
        )

        #expect(normalized.name == "Diezmos locales")
        #expect(normalized.description == "Ingresos")
        #expect(!normalized.isActive)
        #expect(normalized.icon == nil)
    }

    @Test func normalizesTheStoredDefaultIconToNoPayloadValue() {
        let normalized = FinanceCategoryValidator.normalized(
            FinanceCategoryDraft(name: "Diezmos", icon: 0)
        )

        #expect(normalized.icon == nil)
    }
}
