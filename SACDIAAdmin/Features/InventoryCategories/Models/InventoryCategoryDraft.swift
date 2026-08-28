import Foundation

struct InventoryCategoryTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String

    var id: String { locale }

    init(locale: String, name: String = "") {
        self.locale = locale
        self.name = name
    }

    init(translation: InventoryCategoryTranslation) {
        self.init(locale: translation.locale, name: translation.name ?? "")
    }
}

struct InventoryCategoryDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var icon: Int?
    var isActive: Bool
    var translations: [InventoryCategoryTranslationDraft]

    init(
        name: String = "",
        icon: Int? = nil,
        isActive: Bool = false,
        translations: [InventoryCategoryTranslationDraft] = InventoryCategoryDraft.emptyTranslations
    ) {
        self.name = name
        self.icon = icon
        self.isActive = isActive
        self.translations = translations
    }

    init(inventoryCategory: InventoryCategory) {
        self.init(
            name: inventoryCategory.name,
            icon: inventoryCategory.icon == 0 ? nil : inventoryCategory.icon,
            isActive: inventoryCategory.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = inventoryCategory.translations.first(where: { $0.locale == locale }) {
                    return InventoryCategoryTranslationDraft(translation: translation)
                }
                return InventoryCategoryTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [InventoryCategoryTranslationDraft] {
        supportedTranslationLocales.map(InventoryCategoryTranslationDraft.init(locale:))
    }
}
