import Foundation

struct EvidenceReviewItem: Identifiable, Sendable, Equatable {
    let id: EvidenceReviewID
    let status: String
    let memberName: String
    let memberIsDeleted: Bool
    let memberID: String
    let entityName: String
    let sectionName: String
    let entityDescription: String?
    let moduleName: String?
    let fileCount: Int
    let submittedAt: Date?
    let validatedAt: Date?
    let rejectionReason: String?

    init(dto: EvidenceItemDTO) {
        id = EvidenceReviewID(type: dto.type, value: dto.id)
        status = dto.status
        memberName = dto.memberName
        memberIsDeleted = dto.memberIsDeleted
        memberID = dto.memberID
        entityName = dto.entityName
        sectionName = dto.sectionName
        entityDescription = dto.entityDescription
        moduleName = dto.moduleName
        fileCount = dto.fileCount
        submittedAt = dto.submittedAt
        validatedAt = dto.validatedAt
        rejectionReason = dto.rejectionReason
    }
}
