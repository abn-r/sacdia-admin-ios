import Foundation

struct HonorCategory: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let icon: Int?
    let isActive: Bool
    let honorsCount: Int

    init(
        id: Int,
        name: String,
        description: String?,
        icon: Int?,
        isActive: Bool,
        honorsCount: Int
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.icon = icon
        self.isActive = isActive
        self.honorsCount = honorsCount
    }

    init(dto: HonorCategoryDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            description: dto.description,
            icon: dto.icon,
            isActive: dto.active,
            honorsCount: dto.count?.honors ?? 0
        )
    }

    enum CodingKeys: String, CodingKey {
        case id = "honor_category_id"
        case name
        case description
        case icon
        case isActive = "active"
        case honorsCount
    }
}

struct HonorCategoryDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let icon: Int?
    let active: Bool
    let count: HonorCategoryCountDTO?

    enum CodingKeys: String, CodingKey {
        case id = "honor_category_id"
        case name
        case description
        case icon
        case active
        case count = "_count"
    }
}

struct HonorCategoryCountDTO: Decodable, Sendable {
    let honors: Int
}

struct HonorCategoryPageDTO: Decodable, Sendable {
    let items: [HonorCategoryDTO]
    let total: Int
    let page: Int
    let limit: Int
}

struct HonorCategoryPage: Equatable, Sendable {
    let items: [HonorCategory]
    let total: Int
    let page: Int
    let limit: Int

    init(items: [HonorCategory], total: Int, page: Int, limit: Int) {
        self.items = items
        self.total = total
        self.page = page
        self.limit = limit
    }

    init(dto: HonorCategoryPageDTO) {
        self.init(
            items: dto.items.map(HonorCategory.init(dto:)),
            total: dto.total,
            page: dto.page,
            limit: dto.limit
        )
    }
}
