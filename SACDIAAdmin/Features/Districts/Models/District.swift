import Foundation

struct District: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let localFieldID: Int
    let isActive: Bool

    init(
        id: Int,
        name: String,
        localFieldID: Int,
        isActive: Bool
    ) {
        self.id = id
        self.name = name
        self.localFieldID = localFieldID
        self.isActive = isActive
    }

    init(dto: DistrictDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            localFieldID: dto.localFieldID,
            isActive: dto.active
        )
    }
}

struct DistrictDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let localFieldID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "districlub_type_id"
        case name
        case localFieldID = "local_field_id"
        case active
    }
}

struct DistrictLocalFieldOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let isActive: Bool

    init(dto: DistrictLocalFieldOptionDTO) {
        id = dto.id
        name = dto.name
        isActive = dto.active
    }
}

struct DistrictLocalFieldOptionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "local_field_id"
        case name
        case active
    }
}
