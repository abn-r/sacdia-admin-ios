import Foundation

struct Union: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let countryID: Int
    let divisionID: Int
    let isActive: Bool

    init(
        id: Int,
        name: String,
        abbreviation: String,
        countryID: Int,
        divisionID: Int,
        isActive: Bool
    ) {
        self.id = id
        self.name = name
        self.abbreviation = abbreviation
        self.countryID = countryID
        self.divisionID = divisionID
        self.isActive = isActive
    }

    init(dto: UnionDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            abbreviation: dto.abbreviation,
            countryID: dto.countryID,
            divisionID: dto.divisionID,
            isActive: dto.active
        )
    }
}

struct UnionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let countryID: Int
    let divisionID: Int
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "union_id"
        case name
        case abbreviation
        case countryID = "country_id"
        case divisionID = "division_id"
        case active
    }
}

struct UnionCountryOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let isActive: Bool

    init(dto: UnionCountryOptionDTO) {
        id = dto.id
        name = dto.name
        isActive = dto.active
    }
}

struct UnionDivisionOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let isActive: Bool

    init(dto: UnionDivisionOptionDTO) {
        id = dto.id
        name = dto.name
        abbreviation = dto.abbreviation
        isActive = dto.active
    }
}

struct UnionCountryOptionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "country_id"
        case name
        case active
    }
}

struct UnionDivisionOptionDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let abbreviation: String
    let active: Bool

    enum CodingKeys: String, CodingKey {
        case id = "division_id"
        case name
        case abbreviation
        case active
    }
}
