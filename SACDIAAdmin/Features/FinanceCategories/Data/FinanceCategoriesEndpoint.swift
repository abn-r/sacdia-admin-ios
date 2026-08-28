import Foundation

enum FinanceCategoriesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/finance-categories",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: FinanceCategoryDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/finance-categories",
            body: try JSONEncoder().encode(FinanceCategoryCreateRequest(draft: draft))
        )
    }

    static func update(
        id: FinanceCategory.ID,
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/finance-categories/\(id)",
            body: try JSONEncoder().encode(
                FinanceCategoryUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: FinanceCategory.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/finance-categories/\(id)")
    }
}

private struct FinanceCategoryTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: FinanceCategoryTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
    }

    init(update draft: FinanceCategoryTranslationDraft) {
        locale = draft.locale
        name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private struct FinanceCategoryCreateRequest: Encodable {
    let name: String
    let description: String?
    let type: Int
    let icon: Int?
    let active: Bool
    let translations: [FinanceCategoryTranslationRequest]

    init(draft: FinanceCategoryDraft) throws {
        let normalizedName = draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(message: String(localized: "El nombre es obligatorio."))
        }
        guard FinanceCategoryType(rawValue: draft.type) != nil else {
            throw APIError.invalidRequest(message: String(localized: "Selecciona ingreso o egreso."))
        }
        guard draft.icon.map({ $0 >= 0 }) ?? true else {
            throw APIError.invalidRequest(message: String(localized: "El icono debe ser un número igual o mayor a cero."))
        }
        name = normalizedName
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        type = draft.type
        icon = draft.icon
        active = draft.isActive
        translations = Self.normalizedCreateTranslations(draft.translations)
    }

    fileprivate static func normalizedCreateTranslations(
        _ translations: [FinanceCategoryTranslationDraft]
    ) -> [FinanceCategoryTranslationRequest] {
        translations.map { FinanceCategoryTranslationRequest(create: $0) }.filter {
            $0.name != nil || $0.description != nil
        }
    }

    fileprivate static func normalizedUpdateTranslations(
        _ translations: [FinanceCategoryTranslationDraft]
    ) -> [FinanceCategoryTranslationRequest] {
        translations.map { FinanceCategoryTranslationRequest(update: $0) }
    }
}

private struct FinanceCategoryUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let type: Int?
    let icon: Int?
    let active: Bool?
    let translations: [FinanceCategoryTranslationRequest]?

    init(draft: FinanceCategoryDraft, original: FinanceCategoryDraft) {
        name = draft.name == original.name ? nil : draft.name
        description = draft.description == original.description ? nil : draft.description
        type = draft.type == original.type ? nil : draft.type
        icon = Self.iconPayload(draft: draft.icon, original: original.icon)
        active = draft.isActive == original.isActive ? nil : draft.isActive
        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func translationPayload(
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) -> [FinanceCategoryTranslationRequest]? {
        let current = FinanceCategoryCreateRequest.normalizedUpdateTranslations(draft.translations)
        let previous = FinanceCategoryCreateRequest.normalizedUpdateTranslations(original.translations)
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
        // The API accepts only integers. Sending 0 is the canonical way to
        // clear a previously selected icon; `nil` would omit the field.
        return draft ?? 0
    }

    private static func hasContent(_ translation: FinanceCategoryTranslationRequest) -> Bool {
        !(translation.name ?? "").isEmpty || !(translation.description ?? "").isEmpty
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
