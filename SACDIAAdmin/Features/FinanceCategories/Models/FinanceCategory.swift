import Foundation

struct FinanceCategory: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let type: Int
    let icon: Int
    let isActive: Bool
    let translations: [FinanceCategoryTranslation]

    init(
        id: Int,
        name: String,
        description: String?,
        type: Int,
        icon: Int,
        isActive: Bool,
        translations: [FinanceCategoryTranslation] = []
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.type = type
        self.icon = icon
        self.isActive = isActive
        self.translations = translations
    }

    init(dto: FinanceCategoryDTO) {
        self.init(
            id: dto.id,
            name: dto.name,
            description: dto.description,
            type: dto.type,
            icon: dto.icon,
            isActive: dto.active,
            translations: dto.translations ?? []
        )
    }

    var typeTitle: String {
        switch type {
        case FinanceCategoryType.income.rawValue:
            String(localized: "Ingreso")
        case FinanceCategoryType.expense.rawValue:
            String(localized: "Egreso")
        default:
            String(localized: "Tipo \(type)")
        }
    }

    enum CodingKeys: String, CodingKey {
        case id = "finance_category_id"
        case name
        case description
        case type
        case icon
        case isActive = "active"
        case translations
    }
}

enum FinanceCategoryType: Int, CaseIterable, Sendable {
    case income = 1
    case expense = 2

    var title: String {
        switch self {
        case .income: String(localized: "Ingreso")
        case .expense: String(localized: "Egreso")
        }
    }

    var systemImage: String {
        switch self {
        case .income: "arrow.down.circle.fill"
        case .expense: "arrow.up.circle.fill"
        }
    }
}

struct FinanceCategoryDTO: Decodable, Sendable {
    let id: Int
    let name: String
    let description: String?
    let type: Int
    let icon: Int
    let active: Bool
    let translations: [FinanceCategoryTranslation]?

    enum CodingKeys: String, CodingKey {
        case id = "finance_category_id"
        case name
        case description
        case type
        case icon
        case active
        case translations
    }
}

struct FinanceCategoryTranslation: Codable, Equatable, Sendable {
    let locale: String
    let name: String?
    let description: String?
}
