import Foundation

struct ClubIdeal: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let ideal: String?
    let clubTypeID: Int
    let idealOrder: Int
    let isActive: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [ClubIdealTranslation]

    init(
        id: Int,
        name: String,
        ideal: String?,
        clubTypeID: Int,
        idealOrder: Int,
        isActive: Bool,
        createdAt: Date? = nil,
        modifiedAt: Date? = nil,
        translations: [ClubIdealTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.ideal = ideal
        self.clubTypeID = clubTypeID
        self.idealOrder = idealOrder
        self.isActive = isActive
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.translations = translations
    }

    init(dto: ClubIdealDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            ideal: dto.ideal,
            clubTypeID: dto.clubTypeID,
            idealOrder: dto.idealOrder,
            isActive: dto.active,
            createdAt: dto.createdAt,
            modifiedAt: dto.modifiedAt,
            translations: dto.translations ?? []
        )
    }
}

struct ClubIdealDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let ideal: String?
    let clubTypeID: Int
    let idealOrder: Int
    let active: Bool
    let createdAt: Date?
    let modifiedAt: Date?
    let translations: [ClubIdealTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "club_ideal_id"
        case name
        case ideal
        case clubTypeID = "club_type_id"
        case idealOrder = "ideal_order"
        case active
        case createdAt = "created_at"
        case modifiedAt = "modified_at"
        case translations
    }
}

struct ClubIdealTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let ideal: String?
}

/// Read-only lookup value injected by the Club Types feature. This feature does
/// not load club types itself, avoiding a second request for the parent catalog.
struct ClubIdealClubTypeOption: Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let isActive: Bool

    init(id: Int, name: String, isActive: Bool = true) {
        self.id = id
        self.name = name
        self.isActive = isActive
    }

    init(clubType: ClubType) {
        self.init(id: clubType.id, name: clubType.name, isActive: clubType.isActive)
    }
}
