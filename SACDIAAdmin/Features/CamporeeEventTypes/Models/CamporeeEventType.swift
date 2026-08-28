import Foundation

struct CamporeeEventType: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let code: String
    let name: String
    let description: String?
    let displayOrder: Int?
    let isActive: Bool
    let translations: [CamporeeEventTypeTranslation]

    init(
        id: Int,
        code: String,
        name: String,
        description: String?,
        displayOrder: Int? = nil,
        isActive: Bool,
        translations: [CamporeeEventTypeTranslation] = []
    ) {
        self.id = id
        self.code = code
        self.name = name
        self.description = description
        self.displayOrder = displayOrder
        self.isActive = isActive
        self.translations = translations
    }

    init(dto: CamporeeEventTypeDTO) {
        self.init(
            id: dto.id,
            code: dto.code,
            name: dto.name,
            description: dto.description,
            displayOrder: dto.displayOrder,
            isActive: dto.active,
            translations: dto.translations ?? []
        )
    }
}

struct CamporeeEventTypeDTO: Decodable, Sendable {
    let id: Int
    let code: String
    let name: String
    let description: String?
    let displayOrder: Int?
    let active: Bool
    let translations: [CamporeeEventTypeTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "event_type_id"
        case code
        case name
        case description
        case displayOrder = "display_order"
        case active
        case translations
    }
}

struct CamporeeEventTypeTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}

enum CamporeeEventTypesPermissions {
    static let read = Permission(rawValue: "camporee_event_types:read")
    static let create = Permission(rawValue: "camporee_event_types:create")
    static let update = Permission(rawValue: "camporee_event_types:update")
    static let delete = Permission(rawValue: "camporee_event_types:delete")
}
