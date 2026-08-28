import Foundation

enum AllergiesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/allergies",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: AllergyDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/allergies",
            body: try JSONEncoder().encode(AllergyCreateRequest(draft: draft))
        )
    }

    static func update(
        id: Allergy.ID,
        draft: AllergyDraft,
        original: AllergyDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/allergies/\(id)",
            body: try JSONEncoder().encode(
                AllergyUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: Allergy.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/allergies/\(id)")
    }
}

private struct AllergyTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: AllergyTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: AllergyTranslationDraft) {
        locale = draft.locale
        // Empty strings are intentional for PATCH: the backend uses them to
        // clear one locale while preserving the other translation rows.
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct AllergyCreateRequest: Encodable {
    let name: String
    let description: String?
    let active: Bool
    let translations: [AllergyTranslationRequest]

    init(draft: AllergyDraft) throws {
        let normalizedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(
                message: String(localized: "El nombre es obligatorio.")
            )
        }
        name = normalizedName
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        active = draft.isActive
        translations = Self.normalizedCreateTranslations(draft.translations)
    }

    fileprivate static func normalizedCreateTranslations(
        _ translations: [AllergyTranslationDraft]
    ) -> [AllergyTranslationRequest] {
        translations.map { AllergyTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [AllergyTranslationDraft]
    ) -> [AllergyTranslationRequest] {
        translations.map { AllergyTranslationRequest(update: $0) }
    }
}

private struct AllergyUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let active: Bool?
    let translations: [AllergyTranslationRequest]?

    init(draft: AllergyDraft, original: AllergyDraft) {
        name = draft.name == original.name ? nil : draft.name
        // The API updates description only when it receives a string. An
        // explicit empty string clears it; omitting the key leaves it intact.
        description = draft.description == original.description ? nil : draft.description
        active = draft.isActive == original.isActive ? nil : draft.isActive

        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: AllergyDraft,
        original: AllergyDraft
    ) -> [AllergyTranslationRequest]? {
        let current = AllergyCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = AllergyCreateRequest.normalizedUpdateTranslations(original.translations)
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

    private static func hasContent(_ translation: AllergyTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
