import Foundation

enum ActivityTypesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/activity-types",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: ActivityTypeDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/activity-types",
            body: try JSONEncoder().encode(ActivityTypeCreateRequest(draft: draft))
        )
    }

    static func update(
        id: ActivityType.ID,
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/activity-types/\(id)",
            body: try JSONEncoder().encode(
                ActivityTypeUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: ActivityType.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/activity-types/\(id)")
    }
}

private struct ActivityTypeTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: ActivityTypeTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: ActivityTypeTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct ActivityTypeCreateRequest: Encodable {
    let code: String
    let name: String
    let description: String?
    let active: Bool
    let translations: [ActivityTypeTranslationRequest]

    init(draft: ActivityTypeDraft) throws {
        let normalizedCode = draft.code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let normalizedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedCode.isEmpty, !normalizedName.isEmpty else {
            throw APIError.invalidRequest(
                message: String(localized: "El código y el nombre son obligatorios.")
            )
        }
        code = normalizedCode
        name = normalizedName
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        active = draft.isActive
        translations = Self.normalizedCreateTranslations(draft.translations)
    }

    fileprivate static func normalizedCreateTranslations(
        _ translations: [ActivityTypeTranslationDraft]
    ) -> [ActivityTypeTranslationRequest] {
        translations.map { ActivityTypeTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [ActivityTypeTranslationDraft]
    ) -> [ActivityTypeTranslationRequest] {
        translations.map { ActivityTypeTranslationRequest(update: $0) }
    }
}

private struct ActivityTypeUpdateRequest: Encodable {
    let code: String?
    let name: String?
    let description: String?
    let active: Bool?
    let translations: [ActivityTypeTranslationRequest]?

    init(draft: ActivityTypeDraft, original: ActivityTypeDraft) {
        code = draft.code == original.code ? nil : draft.code
        name = draft.name == original.name ? nil : draft.name
        description = draft.description == original.description ? nil : draft.description
        active = draft.isActive == original.isActive ? nil : draft.isActive
        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) -> [ActivityTypeTranslationRequest]? {
        let current = ActivityTypeCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = ActivityTypeCreateRequest.normalizedUpdateTranslations(original.translations)
        guard current != previous else { return nil }

        let currentWithContent = current.filter(hasContent)
        let previousWithContent = previous.filter(hasContent)
        guard !currentWithContent.isEmpty else {
            return previousWithContent.isEmpty ? nil : []
        }

        let currentLocales = Set(currentWithContent.map(\.locale))
        let clearedLocales = Set(previousWithContent.compactMap { previous in
            let currentEntry = current.first { $0.locale == previous.locale }
            return currentEntry.map(hasContent) == false ? previous.locale : nil
        })
        return current.filter { currentLocales.contains($0.locale) || clearedLocales.contains($0.locale) }
    }

    private static func hasContent(_ translation: ActivityTypeTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
