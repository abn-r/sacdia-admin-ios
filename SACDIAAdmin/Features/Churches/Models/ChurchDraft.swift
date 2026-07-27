import Foundation

struct ChurchDraft: Equatable, Sendable {
    var name: String
    var districtID: Int?
    var isActive: Bool

    init(
        name: String = "",
        districtID: Int? = nil,
        isActive: Bool = true
    ) {
        self.name = name
        self.districtID = districtID
        self.isActive = isActive
    }

    init(church: Church) {
        self.init(
            name: church.name,
            districtID: church.districtID,
            isActive: church.isActive
        )
    }
}

struct ChurchListFilters: Equatable, Sendable {
    var districtID: Int?
}
