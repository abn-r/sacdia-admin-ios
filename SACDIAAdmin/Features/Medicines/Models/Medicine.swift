import Foundation

struct Medicine: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [MedicineTranslation]

    init(
        id: Int,
        name: String,
        description: String?,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [MedicineTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: MedicineDTO) {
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

struct MedicineDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [MedicineTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "medicine_id"
        case name
        case description
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct MedicineTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
