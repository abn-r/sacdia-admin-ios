import Foundation

protocol EvidenceReviewRepository: Sendable {
    func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage
    func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail
    func approve(id: EvidenceReviewID, comments: String?) async throws
    func reject(id: EvidenceReviewID, reason: String) async throws
    func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry]
}

/// Evidence attachments and review decisions are sensitive and are never stored locally.
enum EvidenceReviewCachePolicy {
    static let policy: CachePolicy = .noStore
}

enum EvidenceReviewBoundaryError: Error, Sendable {
    case contractUnavailable
}

struct UnavailableEvidenceReviewRepository: EvidenceReviewRepository {
    func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage {
        throw EvidenceReviewBoundaryError.contractUnavailable
    }

    func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail {
        throw EvidenceReviewBoundaryError.contractUnavailable
    }

    func approve(id: EvidenceReviewID, comments: String?) async throws {
        throw EvidenceReviewBoundaryError.contractUnavailable
    }

    func reject(id: EvidenceReviewID, reason: String) async throws {
        throw EvidenceReviewBoundaryError.contractUnavailable
    }

    func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry] {
        throw EvidenceReviewBoundaryError.contractUnavailable
    }
}

struct HTTPEvidenceReviewRepository: EvidenceReviewRepository {
    let client: AuthorizedAPIClient

    func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage {
        let envelope = try await client.execute(
            EvidenceReviewEndpoint.pending(page: page, limit: limit, type: type),
            as: APIEnvelope<EvidencePendingDTO>.self
        )
        return EvidenceReviewPage(dto: envelope.data)
    }

    func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail {
        let envelope = try await client.execute(
            EvidenceReviewEndpoint.detail(id: id),
            as: APIEnvelope<EvidenceReviewDetailDTO>.self
        )
        return try EvidenceReviewDetail(dto: envelope.data)
    }

    func approve(id: EvidenceReviewID, comments: String?) async throws {
        try await client.executeVoid(try EvidenceReviewEndpoint.approve(id: id, comments: comments))
    }

    func reject(id: EvidenceReviewID, reason: String) async throws {
        try await client.executeVoid(try EvidenceReviewEndpoint.reject(id: id, reason: reason))
    }

    func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry] {
        let envelope = try await client.execute(
            EvidenceReviewEndpoint.history(id: id),
            as: APIEnvelope<[EvidenceReviewHistoryEntryDTO]>.self
        )
        return envelope.data.map { EvidenceReviewHistoryEntry(dto: $0, reviewID: id) }
    }
}
