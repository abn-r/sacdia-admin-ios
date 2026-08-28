import Foundation

struct ActivityTypeTranslationDraft: Identifiable, Equatable, Sendable {
    let locale: String
    var name: String
    var description: String

    var id: String { locale }

    init(locale: String, name: String = "", description: String = "") {
        self.locale = locale
        self.name = name
        self.description = description
    }

    init(translation: ActivityTypeTranslation) {
        self.init(
            locale: translation.locale,
            name: translation.name ?? "",
            description: translation.description ?? ""
        )
    }
}

struct ActivityTypeDraft: Equatable, Sendable {
    static let supportedTranslationLocales = ["pt-BR", "en", "fr"]

    var code: String
    var name: String
    var description: String
    var isActive: Bool
    var translations: [ActivityTypeTranslationDraft]

    init(
        code: String = "",
        name: String = "",
        description: String = "",
        isActive: Bool = true,
        translations: [ActivityTypeTranslationDraft] = ActivityTypeDraft.emptyTranslations
    ) {
        self.code = code
        self.name = name
        self.description = description
        self.isActive = isActive
        self.translations = translations
    }

    init(activityType: ActivityType) {
        self.init(
            code: activityType.code,
            name: activityType.name,
            description: activityType.description ?? "",
            isActive: activityType.isActive,
            translations: Self.supportedTranslationLocales.map { locale in
                if let translation = activityType.translations.first(where: { $0.locale == locale }) {
                    return ActivityTypeTranslationDraft(translation: translation)
                }
                return ActivityTypeTranslationDraft(locale: locale)
            }
        )
    }

    private static var emptyTranslations: [ActivityTypeTranslationDraft] {
        supportedTranslationLocales.map(ActivityTypeTranslationDraft.init(locale:))
    }
}
