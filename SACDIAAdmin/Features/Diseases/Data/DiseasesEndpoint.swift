import Foundation

enum DiseasesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/diseases",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: DiseaseDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/diseases",
            body: try JSONEncoder().encode(DiseaseCreateRequest(draft: draft))
        )
    }

    static func update(
        id: Disease.ID,
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/diseases/\(id)",
            body: try JSONEncoder().encode(
                DiseaseUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: Disease.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/diseases/\(id)")
    }
}

private struct DiseaseTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: DiseaseTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: DiseaseTranslationDraft) {
        locale = draft.locale
        // Empty strings are intentional for PATCH: the backend uses them to
        // clear one locale while preserving the other translation rows.
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct DiseaseCreateRequest: Encodable {
    let name: String
    let description: String?
    let active: Bool
    let translations: [DiseaseTranslationRequest]

    init(draft: DiseaseDraft) throws {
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
        _ translations: [DiseaseTranslationDraft]
    ) -> [DiseaseTranslationRequest] {
        translations.map { DiseaseTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [DiseaseTranslationDraft]
    ) -> [DiseaseTranslationRequest] {
        translations.map { DiseaseTranslationRequest(update: $0) }
    }
}

private struct DiseaseUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let active: Bool?
    let translations: [DiseaseTranslationRequest]?

    init(draft: DiseaseDraft, original: DiseaseDraft) {
        name = draft.name == original.name ? nil : draft.name
        // The API updates description only when it receives a string. An
        // explicit empty string clears it; omitting the key leaves it intact.
        description = draft.description == original.description ? nil : draft.description
        active = draft.isActive == original.isActive ? nil : draft.isActive

        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) -> [DiseaseTranslationRequest]? {
        let current = DiseaseCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = DiseaseCreateRequest.normalizedUpdateTranslations(original.translations)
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

    private static func hasContent(_ translation: DiseaseTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
