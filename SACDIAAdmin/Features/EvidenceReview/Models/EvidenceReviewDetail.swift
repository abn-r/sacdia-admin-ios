import Foundation

struct EvidenceReviewDetail: Identifiable, Sendable, Equatable {
    let item: EvidenceReviewItem
    let files: [EvidenceFile]
    let validatedByName: String?
    let honorReviewPacket: HonorReviewPacket?

    var id: EvidenceReviewID { item.id }

    init(dto: EvidenceReviewDetailDTO) throws {
        item = EvidenceReviewItem(dto: dto.item)
        files = try dto.files.map(EvidenceFile.init(dto:))
        validatedByName = dto.validatedByName
        honorReviewPacket = try dto.honorReviewPacket.map(HonorReviewPacket.init(dto:))
    }
}
