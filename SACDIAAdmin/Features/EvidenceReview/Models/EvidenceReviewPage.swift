import Foundation

struct EvidenceReviewPage: Sendable, Equatable {
    let items: [EvidenceReviewItem]
    let total: Int
    let page: Int
    let limit: Int

    init(items: [EvidenceReviewItem], total: Int, page: Int, limit: Int) {
        self.items = items
        self.total = total
        self.page = page
        self.limit = limit
    }

    init(dto: EvidencePendingDTO) {
        items = dto.data.map(EvidenceReviewItem.init(dto:))
        total = dto.total
        page = dto.page
        limit = dto.limit
    }
}
