import Testing
@testable import SACDIAAdmin

@Suite("Evidence Review view identifiers")
struct EvidenceReviewViewIdentifierTests {
    @Test func derivesStableIdentifiersFromCompositeReviewIdentity() {
        let classID = EvidenceReviewID(type: .class, value: 42)
        let honorID = EvidenceReviewID(type: .honor, value: 42)

        #expect(EvidenceReviewViewIdentifier.row(for: classID) == "evidence-review-row-class-42")
        #expect(EvidenceReviewViewIdentifier.detail(for: honorID) == "evidence-review-detail-honor-42")
        #expect(EvidenceReviewViewIdentifier.row(for: classID) != EvidenceReviewViewIdentifier.row(for: honorID))
        #expect(EvidenceReviewViewIdentifier.history(for: "stable-entry") == "evidence-review-history-stable-entry")
    }

    @Test func exposesStableControlIdentifiersForTheReviewFlow() {
        #expect(EvidenceReviewViewIdentifier.queue == "evidence-review-queue")
        #expect(EvidenceReviewViewIdentifier.previousPage == "evidence-review-previous-page")
        #expect(EvidenceReviewViewIdentifier.nextPage == "evidence-review-next-page")
        #expect(EvidenceReviewViewIdentifier.markEvidencePresented == "evidence-review-mark-evidence-presented")
        #expect(EvidenceReviewViewIdentifier.approve == "evidence-review-approve")
        #expect(EvidenceReviewViewIdentifier.reject == "evidence-review-reject")
        #expect(EvidenceReviewViewIdentifier.approvalComments == "evidence-review-approval-comments")
        #expect(EvidenceReviewViewIdentifier.rejectionReason == "evidence-review-rejection-reason")
        #expect(EvidenceReviewViewIdentifier.confirmDecision == "evidence-review-confirm-decision")
        #expect(EvidenceReviewViewIdentifier.decisionResult == "evidence-review-decision-result")
    }

    @Test func presentsKnownStatusesAndHistoryActionsWithoutTechnicalValues() {
        #expect(EvidenceReviewPresentation.statusLabel(for: "PENDING_REVIEW") == "Pendiente de revisión")
        #expect(EvidenceReviewPresentation.statusLabel(for: "SUBMITTED") == "Enviada")
        #expect(EvidenceReviewPresentation.actionLabel(for: "reviewed") == "Revisada")
        #expect(EvidenceReviewPresentation.actionLabel(for: "future_value") != "future_value")
        #expect(EvidenceReviewPresentation.actionLabel(for: "future_value").contains(" "))
    }
}
