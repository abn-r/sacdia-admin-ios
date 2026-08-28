import Foundation

enum HonorCategoriesEndpoint {
    static func list(page: Int, limit: Int, search: String?) -> APIEndpoint {
        let normalizedSearch = search?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .prefix(100)
        let safePage = max(page, 1)
        let safeLimit = min(max(limit, 1), 100)
        var query = [
            APIQueryItem(name: "page", value: String(safePage)),
            APIQueryItem(name: "limit", value: String(safeLimit))
        ]
        if let normalizedSearch, !normalizedSearch.isEmpty {
            query.append(APIQueryItem(name: "search", value: String(normalizedSearch)))
        }
        return APIEndpoint(
            method: .get,
            path: "admin/honor-categories",
            query: query,
            retryPolicy: .transientReadOnce
        )
    }

    static func detail(id: HonorCategory.ID) -> APIEndpoint {
        APIEndpoint(
            method: .get,
            path: "admin/honor-categories/\(id)",
            retryPolicy: .transientReadOnce
        )
    }

    static func create(_ draft: HonorCategoryDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/honor-categories",
            body: try JSONEncoder().encode(HonorCategoryCreateRequest(draft: draft))
        )
    }

    static func update(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/honor-categories/\(id)",
            body: try JSONEncoder().encode(HonorCategoryUpdateRequest(draft: draft, original: original))
        )
    }

    static func deactivate(id: HonorCategory.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/honor-categories/\(id)")
    }
}

private struct HonorCategoryTranslationRequest: Encodable, Equatable {
    let locale: String
    let name: String?
    let description: String?

    init(create draft: HonorCategoryTranslationDraft) {
        locale = draft.locale
        name = draft.name.nilIfEmpty
        description = draft.description.nilIfEmpty
    }

    init(update draft: HonorCategoryTranslationDraft) {
        locale = draft.locale
        name = draft.name
        description = draft.description
    }
}

private struct HonorCategoryCreateRequest: Encodable {
    let name: String
    let description: String?
    let icon: Int?
    let active: Bool
    let translations: [HonorCategoryTranslationRequest]

    init(draft: HonorCategoryDraft) throws {
        let normalizedName = draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(message: String(localized: "El nombre es obligatorio."))
        }
        guard draft.icon.map({ $0 >= 0 }) ?? true else {
            throw APIError.invalidRequest(message: String(localized: "El icono debe ser un número igual o mayor a cero."))
        }
        name = normalizedName
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        icon = draft.icon
        active = draft.isActive
        translations = draft.translations
            .map(HonorCategoryTranslationRequest.init(create:))
            .filter { $0.name != nil || $0.description != nil }
    }
}

private struct HonorCategoryUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let icon: IconUpdate
    let active: Bool?
    let translations: [HonorCategoryTranslationRequest]?

    init(draft: HonorCategoryDraft, original: HonorCategoryDraft) {
        name = draft.name == original.name ? nil : draft.name
        description = draft.description == original.description ? nil : draft.description
        icon = Self.iconPayload(draft: draft.icon, original: original.icon)
        active = draft.isActive == original.isActive ? nil : draft.isActive
        translations = Self.translationPayload(draft: draft, original: original)
    }

    private static func iconPayload(draft: Int?, original: Int?) -> IconUpdate {
        guard draft != original else { return .omit }
        return draft.map(IconUpdate.value) ?? .clear
    }

    private static func translationPayload(
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) -> [HonorCategoryTranslationRequest]? {
        let current = draft.translations.map(HonorCategoryTranslationRequest.init(update:))
        let previous = original.translations.map(HonorCategoryTranslationRequest.init(update:))
        guard current != previous else { return nil }
        return current.filter { !($0.name ?? "").isEmpty || !($0.description ?? "").isEmpty }
    }

    private enum CodingKeys: String, CodingKey {
        case name
        case description
        case icon
        case active
        case translations
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(name, forKey: .name)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(active, forKey: .active)
        try container.encodeIfPresent(translations, forKey: .translations)
        switch icon {
        case .omit:
            break
        case .clear:
            try container.encodeNil(forKey: .icon)
        case let .value(value):
            try container.encode(value, forKey: .icon)
        }
    }
}

private enum IconUpdate: Equatable {
    case omit
    case clear
    case value(Int)
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
