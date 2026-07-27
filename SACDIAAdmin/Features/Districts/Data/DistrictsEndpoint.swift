import Foundation

enum DistrictsEndpoint {
    static func list(
        filters: DistrictListFilters = DistrictListFilters()
    ) -> APIEndpoint {
        let query = filters.localFieldID.map {
            [APIQueryItem(name: "localFieldId", value: String($0))]
        } ?? []
        return APIEndpoint(
            method: .get,
            path: "admin/districts",
            query: query,
            retryPolicy: .transientReadOnce
        )
    }

    static let localFields = APIEndpoint(
        method: .get,
        path: "admin/local-fields",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: DistrictDraft) throws -> APIEndpoint {
        try endpoint(
            method: .post,
            path: "admin/districts",
            draft: draft
        )
    }

    static func update(
        id: Int,
        draft: DistrictDraft
    ) throws -> APIEndpoint {
        try endpoint(
            method: .patch,
            path: "admin/districts/\(id)",
            draft: draft
        )
    }

    static func deactivate(id: Int) -> APIEndpoint {
        APIEndpoint(
            method: .delete,
            path: "admin/districts/\(id)"
        )
    }

    private static func endpoint(
        method: HTTPMethod,
        path: String,
        draft: DistrictDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: method,
            path: path,
            body: try JSONEncoder().encode(
                DistrictMutationRequest(draft: draft)
            )
        )
    }
}

private struct DistrictMutationRequest: Encodable {
    let name: String
    let localFieldID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case localFieldID = "local_field_id"
        case active
    }

    init(draft: DistrictDraft) throws {
        guard let localFieldID = draft.localFieldID else {
            throw APIError.invalidRequest(
                message: String(localized: "Selecciona un campo local.")
            )
        }
        name = draft.name
        self.localFieldID = localFieldID
        active = draft.isActive
    }
}
