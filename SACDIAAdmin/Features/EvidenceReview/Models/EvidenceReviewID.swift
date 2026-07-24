import Foundation

/// The backend's numeric identifiers are unique only within their evidence type.
struct EvidenceReviewID: Codable, Hashable, Sendable {
    let type: EvidenceType
    let value: Int
}
