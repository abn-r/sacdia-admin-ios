import Foundation

struct LocalField: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let unionID: Int
    let isActive: Bool

    init(
        id: Int,
        name: String,
        abbreviation: String,
        unionID: Int,
        isActive: Bool
    ) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation
        self.unionID = unionID
        self.isActive = isActive
    }

    init(dto: LocalFieldDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            abbreviation: dto.abbreviation,
            unionID: dto.unionID,
            isActive: dto.active
        )
    }
}

struct LocalFieldDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let unionID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "local_field_id"
        case name
        case abbreviation
        case unionID = "union_id"
        case active
    }
}

struct LocalFieldUnionOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let isActive: Bool

    init(dto: LocalFieldUnionOptionDTO) {
        id = dto.id
        name = dto.name
        abbreviation = dto.abbreviation
        isActive = dto.active
    }
}

struct LocalFieldUnionOptionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "union_id"
        case name
        case abbreviation
        case active
    }
}
