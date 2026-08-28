import Foundation

struct Allergy: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [AllergyTranslation]

    init(
        id: Int,
        name: String,
        description: String?,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [AllergyTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: AllergyDTO) {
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

struct AllergyDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [AllergyTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "allergy_id"
        case name
        case description
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct AllergyTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
