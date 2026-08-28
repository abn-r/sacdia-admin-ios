import Foundation

struct InventoryCategory: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let icon: Int
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [InventoryCategoryTranslation]

    init(
        id: Int,
        name: String,
        icon: Int,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [InventoryCategoryTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: InventoryCategoryDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            icon: dto.icon ?? 0,
            isActive: dto.active,
            createdAt: dto.createdAt,
            modifiedAt: dto.modifiedAt,
            translations: dto.translations ?? []
        )
    }

    enum CodingKeys: String, CodingKey {
        case id = "inventory_category_id"
        case name
        case icon
        case isActive = "active"
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct InventoryCategoryDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let icon: Int?
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [InventoryCategoryTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "inventory_category_id"
        case name
        case icon
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct InventoryCategoryTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
}
