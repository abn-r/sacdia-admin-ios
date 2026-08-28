import Foundation

enum ClubTypesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/club-types",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: ClubTypeDraft) throws -> APIEndpoint {
        try endpoint(method: .post, path: "admin/club-types", draft: draft)
    }

    static func update(id: Int, draft: ClubTypeDraft) throws -> APIEndpoint {
        try endpoint(method: .patch, path: "admin/club-types/\(id)", draft: draft)
    }

    static func deactivate(id: Int) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/club-types/\(id)")
    }

    private static func endpoint(
        method: HTTPMethod,
        path: String,
        draft: ClubTypeDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: method,
            path: path,
            body: try JSONEncoder().encode(ClubTypeMutationRequest(draft: draft))
        )
    }
}

private struct ClubTypeMutationRequest: Encodable {
    let name: String
    let active: Bool

    init(draft: ClubTypeDraft) throws {
        let normalizedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(
                message: String(localized: "El nombre es obligatorio.")
            )
        }
        name = normalizedName
        active = draft.isActive
    }
}
