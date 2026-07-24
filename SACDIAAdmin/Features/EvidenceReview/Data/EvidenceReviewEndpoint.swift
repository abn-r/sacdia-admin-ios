import Foundation

enum EvidenceReviewEndpoint {
    static func pending(page: Int, limit: Int, type: EvidenceType?) throws -> APIEndpoint {
        guard page >= 1, limit >= 1 else {
            throw APIError.invalidRequest(message: String(localized: "La paginación debe comenzar en 1."))
        }

        var query = [
            APIQueryItem(name: "page", value: String(page)),
            APIQueryItem(name: "limit", value: String(limit))
        ]
        if let type {
            query.append(APIQueryItem(name: "type", value: type.rawValue))
        }

        return APIEndpoint(method: .get, path: "evidence-review/pending", query: query)
    }

    static func detail(id: EvidenceReviewID) -> APIEndpoint {
        APIEndpoint(method: .get, path: path(for: id))
    }

    static func history(id: EvidenceReviewID) -> APIEndpoint {
        APIEndpoint(method: .get, path: "\(path(for: id))/history")
    }

    static func approve(id: EvidenceReviewID, comments: String?) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "\(path(for: id))/approve",
            body: try JSONEncoder().encode(ApproveEvidenceRequest(comments: comments))
        )
    }

    static func reject(id: EvidenceReviewID, reason: String) throws -> APIEndpoint {
        APIEndpoint(
            method: .post,
            path: "\(path(for: id))/reject",
            body: try JSONEncoder().encode(RejectEvidenceRequest(reason: reason))
        )
    }

    private static func path(for id: EvidenceReviewID) -> String {
        "evidence-review/\(id.type.rawValue)/\(id.value)"
    }
}

private struct ApproveEvidenceRequest: Encodable {
    let comments: String?

    enum CodingKeys: String, CodingKey {
        case comments
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(comments, forKey: .comments)
    }
}

private struct RejectEvidenceRequest: Encodable {
    let reason: String
}
