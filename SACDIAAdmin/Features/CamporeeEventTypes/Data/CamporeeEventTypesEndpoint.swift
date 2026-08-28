import Foundation

enum CamporeeEventTypesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/camporee-event-types",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: CamporeeEventTypeDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/camporee-event-types",
            body: try JSONEncoder().encode(CamporeeEventTypeCreateRequest(draft: draft))
        )
    }

    static func update(
        id: CamporeeEventType.ID,
        draft: CamporeeEventTypeDraft,
        original: CamporeeEventTypeDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/camporee-event-types/\(id)",
            body: try JSONEncoder().encode(
                CamporeeEventTypeUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: CamporeeEventType.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/camporee-event-types/\(id)")
    }
}

private struct CamporeeEventTypeTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: CamporeeEventTypeTranslationDraft) {
        locale = draft.locale
        name = Self.optionalValue(draft.name)
        description = Self.optionalValue(draft.description)
    }

    init(update draft: CamporeeEventTypeTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func optionalValue(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

private struct CamporeeEventTypeCreateRequest: Encodable {
    let code: String
    let name: String
    let description: String?
    let displayOrder: Int?
    let active: Bool
    let translations: [CamporeeEventTypeTranslationRequest]

    enum CodingKeys: String, CodingKey {
        case code
        case name
        case description
        case displayOrder = "display_order"
        case active
        case translations
    }

    init(draft: CamporeeEventTypeDraft) throws {
        let normalizedCode = CamporeeEventTypePayloadNormalizer.code(draft.code)
        let normalizedName = draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !normalizedCode.isEmpty, !normalizedName.isEmpty else {
            throw APIError.invalidRequest(
                message: String(localized: "El código y el nombre son obligatorios.")
            )
        }
        code = normalizedCode
        name = normalizedName
        description = CamporeeEventTypeTranslationRequest.optionalValue(draft.description)
        displayOrder = draft.displayOrder
        active = draft.isActive
        translations = Self.normalizedCreateTranslations(draft.translations)
    }

    fileprivate static func normalizedCreateTranslations(
        _ translations: [CamporeeEventTypeTranslationDraft]
    ) -> [CamporeeEventTypeTranslationRequest] {
        translations.map { CamporeeEventTypeTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [CamporeeEventTypeTranslationDraft]
    ) -> [CamporeeEventTypeTranslationRequest] {
        translations.map { CamporeeEventTypeTranslationRequest(update: $0) }
    }
}

private struct CamporeeEventTypeUpdateRequest: Encodable {
    let code: String?
    let name: String?
    let description: String?
    let displayOrder: Int?
    let active: Bool?
    let translations: [CamporeeEventTypeTranslationRequest]?

    enum CodingKeys: String, CodingKey {
        case code
        case name
        case description
        case displayOrder = "display_order"
        case active
        case translations
    }

    init(draft: CamporeeEventTypeDraft, original: CamporeeEventTypeDraft) {
        let normalizedDraftCode = CamporeeEventTypePayloadNormalizer.code(draft.code)
        let normalizedOriginalCode = CamporeeEventTypePayloadNormalizer.code(original.code)
        code = normalizedDraftCode == normalizedOriginalCode ? nil : normalizedDraftCode
        name = draft.name == original.name ? nil : draft.name
        description = draft.description == original.description ? nil : draft.description
        displayOrder = draft.displayOrder == original.displayOrder ? nil : draft.displayOrder
        active = draft.isActive == original.isActive ? nil : draft.isActive
        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: CamporeeEventTypeDraft,
        original: CamporeeEventTypeDraft
    ) -> [CamporeeEventTypeTranslationRequest]? {
        let current = CamporeeEventTypeCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = CamporeeEventTypeCreateRequest.normalizedUpdateTranslations(original.translations)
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

    private static func hasContent(_ translation: CamporeeEventTypeTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private enum CamporeeEventTypePayloadNormalizer {
    static func code(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
