import Foundation

enum UnionsEndpoint {
    static func list(filters: UnionListFilters = UnionListFilters()) -> APIEndpoint {
        var query: [APIQueryItem] = []
        if let countryID = filters.countryID {
            query.append(APIQueryItem(name: "countryId", value: String(countryID)))
        }
        if let divisionID = filters.divisionID {
            query.append(APIQueryItem(name: "divisionId", value: String(divisionID)))
        }
        return APIEndpoint(
            method: .get,
            path: "admin/unions",
            query: query,
            retryPolicy: .transientReadOnce
        )
    }

    static let countries = APIEndpoint(
        method: .get,
        path: "admin/countries",
        retryPolicy: .transientReadOnce
    )

    static let divisions = APIEndpoint(
        method: .get,
        path: "admin/divisions",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: UnionDraft) throws -> APIEndpoint {
        try endpoint(method: .post, path: "admin/unions", draft: draft)
    }

    static func update(id: Int, draft: UnionDraft) throws -> APIEndpoint {
        try endpoint(method: .patch, path: "admin/unions/\(id)", draft: draft)
    }

    static func deactivate(id: Int) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/unions/\(id)")
    }

    private static func endpoint(
        method: HTTPMethod,
        path: String,
        draft: UnionDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: method,
            path: path,
            body: try JSONEncoder().encode(UnionMutationRequest(draft: draft))
        )
    }
}

private struct UnionMutationRequest: Encodable {
    let name: String
    let abbreviation: String
    let countryID: Int
    let divisionID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case abbreviation
        case countryID = "country_id"
        case divisionID = "division_id"
        case active
    }

    init(draft: UnionDraft) throws {
        guard let countryID = draft.countryID, let divisionID = draft.divisionID else {
            throw APIError.invalidRequest(
                message: String(localized: "Selecciona el país y la división.")
            )
        }
        name = draft.name
        abbreviation = draft.abbreviation
        self.countryID = countryID
        self.divisionID = divisionID
        active = draft.isActive
    }
}
