import Foundation

struct Church: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let districtID: Int
    let isActive: Bool

    init(
        id: Int,
        name: String,
        districtID: Int,
        isActive: Bool
    ) {
        self.id = id
        self.name = name
        self.districtID = districtID
        self.isActive = isActive
    }

    init(dto: ChurchDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            districtID: dto.districtID,
            isActive: dto.active
        )
    }
}

struct ChurchDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let districtID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "church_id"
        case name
        case districtID = "districlub_type_id"
        case active
    }
}

struct ChurchDistrictOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let isActive: Bool

    init(dto: ChurchDistrictOptionDTO) {
        id = dto.id
        name = dto.name
        isActive = dto.active
    }
}

struct ChurchDistrictOptionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "districlub_type_id"
        case name
        case active
    }
}
