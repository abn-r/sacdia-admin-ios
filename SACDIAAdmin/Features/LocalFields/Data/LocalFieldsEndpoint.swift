import Foundation

enum LocalFieldsEndpoint {
    static func list(
        filters: LocalFieldListFilters = LocalFieldListFilters()
    ) -> APIEndpoint {
        let query = filters.unionID.map {
            [APIQueryItem(name: "unionId", value: String($0))]
        } ?? []
        return APIEndpoint(
            method: .get,
            path: "admin/local-fields",
            query: query,
            retryPolicy: .transientReadOnce
        )
    }

    static let unions = APIEndpoint(
        method: .get,
        path: "admin/unions",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: LocalFieldDraft) throws -> APIEndpoint {
        try endpoint(
            method: .post,
            path: "admin/local-fields",
            draft: draft
        )
    }

    static func update(
        id: Int,
        draft: LocalFieldDraft
    ) throws -> APIEndpoint {
        try endpoint(
            method: .patch,
            path: "admin/local-fields/\(id)",
            draft: draft
        )
    }

    static func deactivate(id: Int) -> APIEndpoint {
        APIEndpoint(
            method: .delete,
            path: "admin/local-fields/\(id)"
        )
    }

    private static func endpoint(
        method: HTTPMethod,
        path: String,
        draft: LocalFieldDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: method,
            path: path,
            body: try JSONEncoder().encode(
                LocalFieldMutationRequest(draft: draft)
            )
        )
    }
}

private struct LocalFieldMutationRequest: Encodable {
    let name: String
    let abbreviation: String
    let unionID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case abbreviation
        case unionID = "union_id"
        case active
    }

    init(draft: LocalFieldDraft) throws {
        guard let unionID = draft.unionID else {
            throw APIError.invalidRequest(
                message: String(localized: "Selecciona una unión.")
            )
        }
        name = draft.name
        abbreviation = draft.abbreviation
        self.unionID = unionID
        active = draft.isActive
    }
}
