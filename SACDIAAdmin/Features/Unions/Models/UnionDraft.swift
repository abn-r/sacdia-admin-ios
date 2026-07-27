import Foundation

struct UnionDraft: Equatable, Sendable {
    var name: String
    var abbreviation: String
    var countryID: Int?
    var divisionID: Int?
    var isActive: Bool

    init(
        name: String = "",
        abbreviation: String = "",
        countryID: Int? = nil,
        divisionID: Int? = nil,
        isActive: Bool = true
    ) {
        self.name = name
        self.abbreviation = abbreviation
        self.countryID = countryID
        self.divisionID = divisionID
        self.isActive = isActive
    }

    init(union: Union) {
        self.init(
            name: union.name,
            abbreviation: union.abbreviation,
            countryID: union.countryID,
            divisionID: union.divisionID,
            isActive: union.isActive
        )
    }
}

struct UnionListFilters: Equatable, Sendable {
    var countryID: Int?
    var divisionID: Int?
}
