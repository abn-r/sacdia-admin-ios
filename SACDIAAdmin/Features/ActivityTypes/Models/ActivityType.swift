import Foundation

struct ActivityType: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let code: String
    let name: String
    let description: String?
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [ActivityTypeTranslation]

    init(
        id: Int,
        code: String,
        name: String,
        description: String?,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [ActivityTypeTranslation] = []
    ) {
        self.id = id
        self.code = code
        self.name = name
        self.description = description
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: ActivityTypeDTO) {
        self.init(
            id: dto.id,
            code: dto.code,
            name: dto.name,
            description: dto.description,
            isActive: dto.active,
            createdAt: dto.createdAt,
            modifiedAt: dto.modifiedAt,
            translations: dto.translations ?? []
        )
    }
}

struct ActivityTypeDTO: Decodable, Sendable {
    let id: Int
    let code: String
    let name: String
    let description: String?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [ActivityTypeTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "activity_type_id"
        case code
        case name
        case description
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct ActivityTypeTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
