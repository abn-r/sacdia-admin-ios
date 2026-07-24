import CryptoKit
import Foundation

/// Validation logs do not expose an ID. A SHA-256 value creates a stable, non-PII UI identity.
struct EvidenceReviewHistoryEntry: Identifiable, Sendable, Equatable {
    let id: String
    let action: String
    let performedByName: String?
    let comment: String?
    let createdAt: Date

    init(dto: EvidenceReviewHistoryEntryDTO, reviewID: EvidenceReviewID) {
        action = dto.action
        performedByName = dto.performedByName
        comment = dto.comment
        createdAt = dto.createdAt

        let source = [
            reviewID.type.rawValue,
            String(reviewID.value),
            dto.action,
            dto.createdAt.timeIntervalSinceReferenceDate.description,
            dto.performedByName ?? "",
            dto.comment ?? ""
        ].joined(separator: "\u{1F}")
        id = SHA256.hash(data: Data(source.utf8))
            .map { String(format: "%02x", $0) }
            .joined()
    }
}
