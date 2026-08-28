import Foundation

enum ClubIdealsEndpoint {
    static let list = APIEndpoint(
        method: .get,
        path: "admin/club-ideals",
        retryPolicy: .transientReadOnce
    )

    static func create(_ draft: ClubIdealDraft) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "admin/club-ideals",
            body: try JSONEncoder().encode(ClubIdealCreateRequest(draft: draft))
        )
    }

    static func update(
        id: ClubIdeal.ID,
        draft: ClubIdealDraft,
        original: ClubIdealDraft
    ) throws -> APIEndpoint {
        APIEndpoint(
            method: .patch,
            path: "admin/club-ideals/\(id)",
            body: try JSONEncoder().encode(
                ClubIdealUpdateRequest(draft: draft, original: original)
            )
        )
    }

    static func deactivate(id: ClubIdeal.ID) -> APIEndpoint {
        APIEndpoint(method: .delete, path: "admin/club-ideals/\(id)")
    }
}

private struct ClubIdealCreateRequest: Encodable {
    let name: String
    let clubTypeID: Int
    let idealOrder: Int
    let ideal: String?
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case name
        case clubTypeID = "club_type_id"
        case idealOrder = "ideal_order"
        case ideal
        case active
    }

    init(draft: ClubIdealDraft) throws {
        let normalizedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedName.isEmpty,
              let clubTypeID = draft.clubTypeID,
              clubTypeID > 0,
              let idealOrder = draft.idealOrder,
              idealOrder > 0 else {
            throw APIError.invalidRequest(
                message: String(localized: "Completa los campos obligatorios del ideal.")
            )
        }

        name = normalizedName
        self.clubTypeID = clubTypeID
        self.idealOrder = idealOrder
        ideal = draft.ideal.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        active = draft.isActive
    }
}

private struct ClubIdealUpdateRequest: Encodable {
    let name: String?
    let idealOrder: Int?
    let ideal: String?
    let active: Bool?

    enum CodingKeys: String, CodingKey {
        case name
        case idealOrder = "ideal_order"
        case ideal
        case active
    }

    init(draft: ClubIdealDraft, original: ClubIdealDraft) {
        name = draft.name == original.name ? nil : draft.name
        idealOrder = draft.idealOrder == original.idealOrder ? nil : draft.idealOrder
        // The backend applies `ideal` only when it receives a string. Sending
        // an explicit empty value is therefore required to clear an existing
        // ideal; omitting the key means "leave it unchanged".
        ideal = draft.ideal == original.ideal ? nil : draft.ideal
        active = draft.isActive == original.isActive ? nil : draft.isActive
    }
}
