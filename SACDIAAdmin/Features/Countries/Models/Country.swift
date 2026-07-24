import Foundation

struct Country: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let isActive: Bool

    init(id: Int, name: String, abbreviation: String, isActive: Bool) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation
        self.isActive = isActive
    }

    init(dto: CountryDTO) {
        self.init(id: dto.id, name: dto.name, abbreviation: dto.abbreviation, isActive: dto.active)
    }
}

struct CountryDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "country_id"
        case name
        case abbreviation
        case active
    }
}
