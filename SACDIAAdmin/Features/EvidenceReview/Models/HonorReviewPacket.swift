import Foundation

struct HonorReviewProgress: Sendable, Equatable {
    let totalRequirements: Int
    let completedCount: Int
    let percentage: Double
}

struct HonorRequirementReview: Identifiable, Sendable, Equatable {
    let id: Int
    let number: String
    let displayLabel: String?
    let text: String
    let requiresEvidence: Bool
    let isCompleted: Bool
    let textResponse: String?
    let completedAt: Date?
    let evidenceCount: Int
    let evidences: [EvidenceFile]

    init(dto: HonorRequirementReviewDTO) throws {
        id = dto.requirementID
        number = dto.requirementNumber
        displayLabel = dto.displayLabel
        text = dto.requirementText
        requiresEvidence = dto.requiresEvidence
        isCompleted = dto.completed
        textResponse = dto.textResponse
        completedAt = dto.completedAt
        evidenceCount = dto.evidenceCount
        evidences = try (dto.evidences ?? []).map(EvidenceFile.init(dto:))
    }
}

struct HonorReviewPacket: Identifiable, Sendable, Equatable {
    let id: Int
    let honorID: Int
    let honorName: String
    let validationStatus: String
    let completionMode: String
    let progress: HonorReviewProgress
    let completedFormatFile: EvidenceFile?
    let generalFiles: [EvidenceFile]
    let requirementFiles: [EvidenceFile]
    let requirements: [HonorRequirementReview]

    init(dto: HonorReviewPacketDTO) throws {
        id = dto.userHonorID
        honorID = dto.honorID
        honorName = dto.honorName
        validationStatus = dto.validationStatus
        completionMode = dto.completionMode
        progress = HonorReviewProgress(dto: dto.progress)
        completedFormatFile = try dto.completedFormatFile.map(EvidenceFile.init(dto:))
        generalFiles = try dto.generalFiles.map(EvidenceFile.init(dto:))
        requirementFiles = try dto.requirementFiles.map(EvidenceFile.init(dto:))
        requirements = try (dto.requirements ?? []).map(HonorRequirementReview.init(dto:))
    }
}

private extension HonorReviewProgress {
    init(dto: HonorReviewProgressDTO) {
        totalRequirements = dto.totalRequirements
        completedCount = dto.completedCount
        percentage = dto.progressPercentage
    }
}
