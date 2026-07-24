import Foundation

enum EvidenceReviewViewIdentifier {
    static let queue = "evidence-review-queue"
    static let typeFilter = "evidence-review-type-filter"
    static let previousPage = "evidence-review-previous-page"
    static let nextPage = "evidence-review-next-page"
    static let markEvidencePresented = "evidence-review-mark-evidence-presented"
    static let approve = "evidence-review-approve"
    static let reject = "evidence-review-reject"
    static let approvalComments = "evidence-review-approval-comments"
    static let rejectionReason = "evidence-review-rejection-reason"
    static let confirmDecision = "evidence-review-confirm-decision"
    static let decisionResult = "evidence-review-decision-result"

    static func row(for reviewID: EvidenceReviewID) -> String {
        "evidence-review-row-\(reviewID.type.rawValue)-\(reviewID.value)"
    }

    static func detail(for reviewID: EvidenceReviewID) -> String {
        "evidence-review-detail-\(reviewID.type.rawValue)-\(reviewID.value)"
    }

    static func history(for entryID: String) -> String {
        "evidence-review-history-\(entryID)"
    }
}

enum EvidenceReviewPresentation {
    static func statusLabel(for rawStatus: String) -> String {
        switch rawStatus.uppercased() {
        case "SUBMITTED":
            String(localized: "Enviada")
        case "PENDING_REVIEW", "PENDING":
            String(localized: "Pendiente de revisión")
        case "VALIDATED", "APPROVED":
            String(localized: "Aprobada")
        case "REJECTED":
            String(localized: "Rechazada")
        case "IN_PROGRESS":
            String(localized: "En progreso")
        default:
            readableFallback(rawStatus)
        }
    }

    static func actionLabel(for rawAction: String) -> String {
        switch rawAction.lowercased() {
        case "submitted":
            String(localized: "Enviada")
        case "reviewed":
            String(localized: "Revisada")
        case "approved":
            String(localized: "Aprobada")
        case "rejected":
            String(localized: "Rechazada")
        default:
            readableFallback(rawAction)
        }
    }

    private static func readableFallback(_ rawValue: String) -> String {
        rawValue
            .replacingOccurrences(of: "_", with: " ")
            .lowercased()
            .localizedCapitalized
    }
}
