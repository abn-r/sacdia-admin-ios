import Testing
@testable import SACDIAAdmin

@Suite("Validación de categorías de honores")
struct HonorCategoryValidatorTests {
    @Test func requiresNameAndANonNegativeOptionalIcon() {
        let missing = HonorCategoryValidator.validate(HonorCategoryDraft(name: "", icon: -1))
        #expect(missing.map(\.field) == ["name", "icon"])

        let tooLong = HonorCategoryValidator.validate(
            HonorCategoryDraft(name: String(repeating: "a", count: 101))
        )
        #expect(tooLong.map(\.field) == ["name"])
    }

    @Test func normalizesNameDescriptionAndWriteOnlyTranslations() {
        var draft = HonorCategoryDraft(
            name: "  Logro   misionero ",
            description: "  Misión  ",
            icon: 5
        )
        draft.translations[1].name = "  Missionary   achievement "

        let normalized = HonorCategoryValidator.normalized(draft)
        #expect(normalized.name == "Logro misionero")
        #expect(normalized.description == "Misión")
        #expect(normalized.translations[1].name == "Missionary   achievement")
    }
}
