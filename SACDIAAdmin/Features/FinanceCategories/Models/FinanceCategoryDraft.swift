import Foundation

struct FinanceCategoryTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: FinanceCategoryTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct FinanceCategoryDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var description: String
    var type: Int
    var icon: Int?
    var isActive: Bool
    var translations: [FinanceCategoryTranslationDraft]

    init(
        name: String = "",
        description: String = "",
        type: Int = FinanceCategoryType.income.rawValue,
        icon: Int? = nil,
        isActive: Bool = false,
        translations: [FinanceCategoryTranslationDraft] = FinanceCategoryDraft.emptyTranslations
    ) {
        self.name = name
        self.description = description
        self.type = type
        self.icon = icon
        self.isActive = isActive
        self.translations = translations
    }

    init(financeCategory: FinanceCategory) {
        self.init(
            name: financeCategory.name,
            description: financeCategory.description ?? "",
            type: financeCategory.type,
            icon: financeCategory.icon,
            isActive: financeCategory.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = financeCategory.translations.first(where: { $0.locale == locale }) {
                    return FinanceCategoryTranslationDraft(translation: translation)
                }
                return FinanceCategoryTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [FinanceCategoryTranslationDraft] {
        supportedTranslationLocales.map(FinanceCategoryTranslationDraft.init(locale:))
    }
}
