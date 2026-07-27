import Foundation

struct DistrictDraft: Equatable, Sendable {
    var name: String
    var localFieldID: Int?
    var isActive: Bool

    init(
        name: String = "",
        localFieldID: Int? = nil,
        isActive: Bool = true
    ) {
        self.name = name
        self.localFieldID = localFieldID
        self.isActive = isActive
    }

    init(district: District) {
        self.init(
            name: district.name,
            localFieldID: district.localFieldID,
            isActive: district.isActive
        )
    }
}

struct DistrictListFilters: Equatable, Sendable {
    var localFieldID: Int?
}
