import Foundation

struct LocalFieldDraft: Equatable, Sendable {
    var name: String
    var abbreviation: String
    var unionID: Int?
    var isActive: Bool

    init(
        name: String = "",
        abbreviation: String = "",
        unionID: Int? = nil,
        isActive: Bool = true
    ) {
        self.name = name
        self.abbreviation = abbreviation
        self.unionID = unionID
        self.isActive = isActive
    }

    init(localField: LocalField) {
        self.init(
            name: localField.name,
            abbreviation: localField.abbreviation,
            unionID: localField.unionID,
            isActive: localField.isActive
        )
    }
}

struct LocalFieldListFilters: Equatable, Sendable {
    var unionID: Int?
}
