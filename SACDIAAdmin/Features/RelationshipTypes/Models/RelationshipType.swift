import Foundation

struct RelationshipType: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let name: String
    let description: String?
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [RelationshipTypeTranslation]

    init(
        id: String,
        name: String,
        description: String?,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [RelationshipTypeTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: RelationshipTypeDTO) {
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

struct RelationshipTypeDTO: Decodable, Sendable {
    let id: String
    let name: String
    let description: String?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [RelationshipTypeTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "relationship_type_id"
        case name
        case description
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct RelationshipTypeTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
