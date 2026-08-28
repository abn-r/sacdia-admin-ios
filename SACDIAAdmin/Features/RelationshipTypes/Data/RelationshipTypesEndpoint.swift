import Foundation

enum RelationshipTypesEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/relationship-types",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: RelationshipTypeDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/relationship-types",
            body: try JSONEncoder().encode(RelationshipTypeCreateRequest(draft: draft))
        )
    }

    static func update(
        id: RelationshipType.ID,
        draft: RelationshipTypeDraft,
        original: RelationshipTypeDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/relationship-types/\(id)",
            body: try JSONEncoder().encode(
                RelationshipTypeUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: RelationshipType.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/relationship-types/\(id)")
    }
}

private struct RelationshipTypeCreateRequest: Encodable {
    let name: String
    let description: String?
    let active: Bool

    init(draft: RelationshipTypeDraft) throws {
        let normalizedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty else {
            throw APIError.invalidRequest(
                message: String(localized: "El nombre es obligatorio.")
            )
        }
        name = normalizedName
        description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        active = draft.isActive
    }
}

private struct RelationshipTypeUpdateRequest: Encodable {
    let name: String?
    let description: String?
    let active: Bool?

    init(draft: RelationshipTypeDraft, original: RelationshipTypeDraft) {
        name = draft.name == original.name ? nil : draft.name
        // The API updates description only when it receives a string. An
        // explicit empty string clears it; omitting the key leaves it intact.
        description = draft.description == original.description ? nil : draft.description
        active = draft.isActive == original.isActive ? nil : draft.isActive
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
