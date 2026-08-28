import Foundation

enum MedicinesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/medicines",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: MedicineDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/medicines",
            body: try JSONEncoder().encode(MedicineCreateRequest(draft: draft))
        )
    }

    static func update(
        id: Medicine.ID,
        draft: MedicineDraft,
        original: MedicineDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/medicines/\(id)",
            body: try JSONEncoder().encode(
                MedicineUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: Medicine.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/medicines/\(id)")
    }
}

private struct MedicineTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: MedicineTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: MedicineTranslationDraft) {
        locale = draft.locale
        // Empty strings are intentional for PATCH: the backend uses them to
        // clear one locale while preserving the other translation rows.
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct MedicineCreateRequest: Encodable {
    let name: String
    let description: String?
    let active: Bool
    let translations: [MedicineTranslationRequest]

    init(draft: MedicineDraft) throws {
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
        _ translations: [MedicineTranslationDraft]
    ) -> [MedicineTranslationRequest] {
        translations.map { MedicineTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [MedicineTranslationDraft]
    ) -> [MedicineTranslationRequest] {
        translations.map { MedicineTranslationRequest(update: $0) }
    }
}

private struct MedicineUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let active: Bool?
    let translations: [MedicineTranslationRequest]?

    init(draft: MedicineDraft, original: MedicineDraft) {
        name = draft.name == original.name ? nil : draft.name
        // The API updates description only when it receives a string. An
        // explicit empty string clears it; omitting the key leaves it intact.
        description = draft.description == original.description ? nil : draft.description
        active = draft.isActive == original.isActive ? nil : draft.isActive

        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: MedicineDraft,
        original: MedicineDraft
    ) -> [MedicineTranslationRequest]? {
        let current = MedicineCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = MedicineCreateRequest.normalizedUpdateTranslations(original.translations)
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

    private static func hasContent(_ translation: MedicineTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
