import Foundation

struct ClubType: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let isActive: Bool

    init(id: Int, name: String, isActive: Bool) {
        self.id = id
        self.name = name
        self.isActive = isActive
    }

    init(dto: ClubTypeDTO) {
        self.init(id: dto.id, name: dto.name, isActive: dto.active)
    }
}

struct ClubTypeDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "club_type_id"
        case name
        case active
    }
}
