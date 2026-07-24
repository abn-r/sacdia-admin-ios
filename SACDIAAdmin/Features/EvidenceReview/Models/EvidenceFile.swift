import Foundation

struct EvidenceFile: Identifiable, Sendable, Equatable {
    let id: Int
    let url: URL
    let name: String
    let mimeType: String
    let uploadedAt: Date

    init(dto: EvidenceFileDTO) throws {
        guard let url = URL(string: dto.fileURL),
              url.scheme?.lowercased() == "https",
              url.host?.isEmpty == false else {
            throw EvidenceReviewMappingError.invalidFileURL(dto.fileURL)
        }

        id = dto.evidenceFileID
        self.url = url
        name = dto.fileName
        mimeType = dto.fileType
        uploadedAt = dto.uploadedAt
    }
}
