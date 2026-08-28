import Foundation

struct CamporeeEventTypeTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: CamporeeEventTypeTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct CamporeeEventTypeDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var code: String
    var name: String
    var description: String
    var displayOrder: Int?
    var isActive: Bool
    var translations: [CamporeeEventTypeTranslationDraft]

    init(
        code: String = "",
        name: String = "",
        description: String = "",
        displayOrder: Int? = nil,
        isActive: Bool = true,
        translations: [CamporeeEventTypeTranslationDraft] = CamporeeEventTypeDraft.emptyTranslations
    ) {
        self.code = code
        self.name = name
        self.description = description
        self.displayOrder = displayOrder
        self.isActive = isActive
        self.translations = translations
    }

    init(camporeeEventType: CamporeeEventType) {
        self.init(
            code: camporeeEventType.code,
            name: camporeeEventType.name,
            description: camporeeEventType.description ?? "",
            displayOrder: camporeeEventType.displayOrder,
            isActive: camporeeEventType.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = camporeeEventType.translations.first(where: { $0.locale == locale }) {
                    return CamporeeEventTypeTranslationDraft(translation: translation)
                }
                return CamporeeEventTypeTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [CamporeeEventTypeTranslationDraft] {
        supportedTranslationLocales.map(CamporeeEventTypeTranslationDraft.init(locale:))
    }
}
