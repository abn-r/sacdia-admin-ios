import Foundation

enum EvidenceReviewMappingError: Error, Sendable, Equatable {
    case invalidFileURL(String)
}

struct EvidenceFileDTO: Decodable, Sendable {
    let evidenceFileID: Int
    let fileURL: String
    let fileName: String
    let fileType: String
    let uploadedAt: Date

    enum CodingKeys: String, CodingKey {
        case evidenceFileID = "evidence_file_id"
        case fileURL = "file_url"
        case fileName = "file_name"
        case fileType = "file_type"
        case uploadedAt = "uploaded_at"
    }
}

struct EvidenceItemDTO: Decodable, Sendable {
    let id: Int
    let type: EvidenceType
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

    enum CodingKeys: String, CodingKey {
        case id
        case type
        case status
        case memberName = "member_name"
        case memberIsDeleted = "member_is_deleted"
        case memberID = "member_id"
        case entityName = "entity_name"
        case sectionName = "section_name"
        case entityDescription = "entity_description"
        case moduleName = "module_name"
        case fileCount = "file_count"
        case submittedAt = "submitted_at"
        case validatedAt = "validated_at"
        case rejectionReason = "rejection_reason"
    }
}

struct EvidenceReviewDetailDTO: Decodable, Sendable {
    let item: EvidenceItemDTO
    let files: [EvidenceFileDTO]
    let validatedByName: String?
    let honorReviewPacket: HonorReviewPacketDTO?

    enum CodingKeys: String, CodingKey {
        case files
        case validatedByName = "validated_by_name"
        case honorReviewPacket = "honor_review_packet"
    }

    init(from decoder: Decoder) throws {
        item = try EvidenceItemDTO(from: decoder)
        let container = try decoder.container(keyedBy: CodingKeys.self)
        files = try container.decode([EvidenceFileDTO].self, forKey: .files)
        validatedByName = try container.decodeIfPresent(String.self, forKey: .validatedByName)
        honorReviewPacket = try container.decodeIfPresent(HonorReviewPacketDTO.self, forKey: .honorReviewPacket)
    }
}

struct HonorReviewProgressDTO: Decodable, Sendable {
    let totalRequirements: Int
    let completedCount: Int
    let progressPercentage: Double

    enum CodingKeys: String, CodingKey {
        case totalRequirements = "total_requirements"
        case completedCount = "completed_count"
        case progressPercentage = "progress_percentage"
    }
}

struct HonorRequirementReviewDTO: Decodable, Sendable {
    let requirementID: Int
    let requirementNumber: String
    let displayLabel: String?
    let requirementText: String
    let requiresEvidence: Bool
    let completed: Bool
    let textResponse: String?
    let completedAt: Date?
    let evidenceCount: Int
    let evidences: [EvidenceFileDTO]?

    enum CodingKeys: String, CodingKey {
        case requirementID = "requirement_id"
        case requirementNumber = "requirement_number"
        case displayLabel = "display_label"
        case requirementText = "requirement_text"
        case requiresEvidence = "requires_evidence"
        case completed
        case textResponse = "text_response"
        case completedAt = "completed_at"
        case evidenceCount = "evidence_count"
        case evidences
    }
}

struct HonorReviewPacketDTO: Decodable, Sendable {
    let userHonorID: Int
    let honorID: Int
    let honorName: String
    let validationStatus: String
    let completionMode: String
    let progress: HonorReviewProgressDTO
    let completedFormatFile: EvidenceFileDTO?
    let generalFiles: [EvidenceFileDTO]
    let requirementFiles: [EvidenceFileDTO]
    let requirements: [HonorRequirementReviewDTO]?

    enum CodingKeys: String, CodingKey {
        case userHonorID = "user_honor_id"
        case honorID = "honor_id"
        case honorName = "honor_name"
        case validationStatus = "validation_status"
        case completionMode = "completion_mode"
        case progress
        case completedFormatFile = "completed_format_file"
        case generalFiles = "general_files"
        case requirementFiles = "requirement_files"
        case requirements
    }
}

struct EvidenceReviewHistoryEntryDTO: Decodable, Sendable {
    let action: String
    let performedByName: String?
    let comment: String?
    let createdAt: Date

    enum CodingKeys: String, CodingKey {
        case action
        case performedByName = "performed_by_name"
        case comment
        case createdAt = "created_at"
    }
}

struct EvidencePendingDTO: Decodable, Sendable {
    let data: [EvidenceItemDTO]
    let total: Int
    let page: Int
    let limit: Int
}
