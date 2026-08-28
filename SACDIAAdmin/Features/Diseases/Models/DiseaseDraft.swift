import Foundation

struct DiseaseTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: DiseaseTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct DiseaseDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var description: String
    var isActive: Bool
    var translations: [DiseaseTranslationDraft]

    init(
        name: String = "",
        description: String = "",
        isActive: Bool = true,
        translations: [DiseaseTranslationDraft] = DiseaseDraft.emptyTranslations
    ) {
        self.name = name
        self.description = description
        self.isActive = isActive
        self.translations = translations
    }

    init(disease: Disease) {
        self.init(
            name: disease.name,
            description: disease.description ?? "",
            isActive: disease.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = disease.translations.first(where: { $0.locale == locale }) {
                    return DiseaseTranslationDraft(translation: translation)
                }
                return DiseaseTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [DiseaseTranslationDraft] {
        supportedTranslationLocales.map(DiseaseTranslationDraft.init(locale:))
    }
}
