import Foundation

enum ChurchesEndpoint {
    static func list(
        filters: ChurchListFilters = ChurchListFilters()
    ) -> APIEndpoint {
        let query = filters.districtID.map {
            [APIQueryItem(name: "districtId", value: String($0))]
        } ?? []
        return APIEndpoint(
            method: .get,
            path: "admin/churches",
            query: query,
            retryPolicy: .transientReadOnce
        )
    }

    static let districts = APIEndpoint(
        method: .get,
        path: "admin/districts",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: ChurchDraft) throws -> APIEndpoint {
        try endpoint(
            method: .post,
            path: "admin/churches",
            draft: draft
        )
    }

    static func update(
        id: Int,
        draft: ChurchDraft
    ) throws -> APIEndpoint {
        try endpoint(
            method: .patch,
            path: "admin/churches/\(id)",
            draft: draft
        )
    }

    static func deactivate(id: Int) -> APIEndpoint {
        APIEndpoint(
            method: .delete,
            path: "admin/churches/\(id)"
        )
    }

    private static func endpoint(
        method: HTTPMethod,
        path: String,
        draft: ChurchDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: method,
            path: path,
            body: try JSONEncoder().encode(
                ChurchMutationRequest(draft: draft)
            )
        )
    }
}

private struct ChurchMutationRequest: Encodable {
    let name: String
    let districtID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case districtID = "district_id"
        case active
    }

    init(draft: ChurchDraft) throws {
        guard let districtID = draft.districtID else {
            throw APIError.invalidRequest(
                message: String(localized: "Selecciona un distrito.")
            )
        }
        name = draft.name
        self.districtID = districtID
        active = draft.isActive
    }
}
