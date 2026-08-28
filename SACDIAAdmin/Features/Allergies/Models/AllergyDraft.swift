import Foundation

struct AllergyTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: AllergyTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct AllergyDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var description: String
    var isActive: Bool
    var translations: [AllergyTranslationDraft]

    init(
        name: String = "",
        description: String = "",
        isActive: Bool = true,
        translations: [AllergyTranslationDraft] = AllergyDraft.emptyTranslations
    ) {
        self.name = name
        self.description = description
        self.isActive = isActive
        self.translations = translations
    }

    init(allergy: Allergy) {
        self.init(
            name: allergy.name,
            description: allergy.description ?? "",
            isActive: allergy.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = allergy.translations.first(where: { $0.locale == locale }) {
                    return AllergyTranslationDraft(translation: translation)
                }
                return AllergyTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [AllergyTranslationDraft] {
        supportedTranslationLocales.map(AllergyTranslationDraft.init(locale:))
    }
}
