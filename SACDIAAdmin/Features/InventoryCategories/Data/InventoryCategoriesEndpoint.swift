import Foundation

enum InventoryCategoriesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/inventory-categories",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: InventoryCategoryDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/inventory-categories",
            body: try JSONEncoder().encode(InventoryCategoryCreateRequest(draft: draft))
        )
    }

    static func update(
        id: InventoryCategory.ID,
        draft: InventoryCategoryDraft,
        original: InventoryCategoryDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/inventory-categories/\(id)",
            body: try JSONEncoder().encode(
                InventoryCategoryUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: InventoryCategory.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/inventory-categories/\(id)")
    }
}

private struct InventoryCategoryTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?

    init(create draft: InventoryCategoryTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: InventoryCategoryTranslationDraft) {
        locale = draft.locale
        // Empty is deliberate on PATCH: it deletes only this locale.
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct InventoryCategoryCreateRequest: Encodable {
    let name: String
    let icon: Int?
    let active: Bool
    let translations: [InventoryCategoryTranslationRequest]

    init(draft: InventoryCategoryDraft) throws {
        let normalizedName = draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(message: String(localized: "El nombre es obligatorio."))
        }
        guard draft.icon.map({ $0 >= 0 }) ?? true else {
            throw APIError.invalidRequest(message: String(localized: "El icono debe ser un número igual o mayor a cero."))
        }
        name = normalizedName
        icon = draft.icon
        active = draft.isActive
        translations = Self.normalizedCreateTranslations(draft.translations)
    }

    fileprivate static func normalizedCreateTranslations(
        _ translations: [InventoryCategoryTranslationDraft]
    ) -> [InventoryCategoryTranslationRequest] {
        translations.map { InventoryCategoryTranslationRequest(create: $0) }.filter { $0.name != nil }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [InventoryCategoryTranslationDraft]
    ) -> [InventoryCategoryTranslationRequest] {
        translations.map { InventoryCategoryTranslationRequest(update: $0) }
    }
}

private struct InventoryCategoryUpdateRequest: Encodable {
    let name: String?
    let icon: Int?
    let active: Bool?
    let translations: [InventoryCategoryTranslationRequest]?

    init(draft: InventoryCategoryDraft, original: InventoryCategoryDraft) {
        name = draft.name == original.name ? nil : draft.name
        icon = Self.iconPayload(draft: draft.icon, original: original.icon)
        active = draft.isActive == original.isActive ? nil : draft.isActive
        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: InventoryCategoryDraft,
        original: InventoryCategoryDraft
    ) -> [InventoryCategoryTranslationRequest]? {
        let current = InventoryCategoryCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = InventoryCategoryCreateRequest.normalizedUpdateTranslations(original.translations)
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

    private static func iconPayload(draft: Int?, original: Int?) -> Int? {
        guard draft != original else { return nil }
        // The API stores an integer; 0 is the only explicit clear representation.
        return draft ?? 0
    }

    private static func hasContent(_ translation: InventoryCategoryTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
