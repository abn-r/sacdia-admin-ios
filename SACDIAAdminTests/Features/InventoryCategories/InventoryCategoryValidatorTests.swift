import Testing
@testable import SACDIAAdmin

@Suite("Validación de categorías de inventario")
struct InventoryCategoryValidatorTests {
    @Test func requiresNameAndNonNegativeIcon() {
        let missing = InventoryCategoryValidator.validate(InventoryCategoryDraft(name: "", icon: -1))
        #expect(missing.map(\.field) == ["name", "icon"])

        let tooLong = InventoryCategoryValidator.validate(
            InventoryCategoryDraft(name: String(repeating: "a", count: 101))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesWhitespaceAndStoredDefaultIcon() {
        let normalized = InventoryCategoryValidator.normalized(
            InventoryCategoryDraft(name: "  Equipamiento   de campamento ", icon: 0)
        )

        #expect(normalized.name == "Equipamiento de campamento")
        #expect(normalized.icon == nil)
    }
}
