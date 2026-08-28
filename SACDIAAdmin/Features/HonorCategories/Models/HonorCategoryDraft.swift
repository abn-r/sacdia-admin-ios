import Foundation

struct HonorCategoryTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }
}

struct HonorCategoryDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var description: String
    var icon: Int?
    var isActive: Bool
    /// The published read contract omits translations, so these values are write-only.
    var translations: [HonorCategoryTranslationDraft]

    init(
        name: String = "",
        description: String = "",
        icon: Int? = nil,
        isActive: Bool = true,
        translations: [HonorCategoryTranslationDraft] = Self.emptyTranslations
    ) {
        self.name = name
        self.description = description
        self.icon = icon
        self.isActive = isActive
        self.translations = translations
    }

    init(honorCategory: HonorCategory) {
        self.init(
            name: honorCategory.name,
            description: honorCategory.description ?? "",
            icon: honorCategory.icon,
            isActive: honorCategory.isActive
        )
    }

    private static var emptyTranslations: [HonorCategoryTranslationDraft] {
        supportedTranslationLocales.map(HonorCategoryTranslationDraft.init(locale:))
    }
}
