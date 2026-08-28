import Foundation

struct Disease: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [DiseaseTranslation]

    init(
        id: Int,
        name: String,
        description: String?,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [DiseaseTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: DiseaseDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            description: dto.description,
            isActive: dto.active,
            createdAt: dto.createdAt,
            modifiedAt: dto.modifiedAt,
            translations: dto.translations ?? []
        )
    }
}

struct DiseaseDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [DiseaseTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "disease_id"
        case name
        case description
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct DiseaseTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
