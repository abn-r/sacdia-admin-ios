import Foundation

struct MedicineTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: MedicineTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct MedicineDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var name: String
    var description: String
    var isActive: Bool
    var translations: [MedicineTranslationDraft]

    init(
        name: String = "",
        description: String = "",
        isActive: Bool = true,
        translations: [MedicineTranslationDraft] = MedicineDraft.emptyTranslations
    ) {
        self.name = name
        self.description = description
        self.isActive = isActive
        self.translations = translations
    }

    init(medicine: Medicine) {
        self.init(
            name: medicine.name,
            description: medicine.description ?? "",
            isActive: medicine.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = medicine.translations.first(where: { $0.locale == locale }) {
                    return MedicineTranslationDraft(translation: translation)
                }
                return MedicineTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [MedicineTranslationDraft] {
        supportedTranslationLocales.map(MedicineTranslationDraft.init(locale:))
    }
}
