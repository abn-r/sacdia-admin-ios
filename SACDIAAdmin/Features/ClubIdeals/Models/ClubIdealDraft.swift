import Foundation

struct ClubIdealDraft: Equatable, Sendable {
    var name: String
    var ideal: String
    var clubTypeID: Int?
    var idealOrder: Int?
    var isActive: Bool

    init(
        name: String = "",
        ideal: String = "",
        clubTypeID: Int? = nil,
        idealOrder: Int? = 1,
        isActive: Bool = true
    ) {
        self.name = name
        self.ideal = ideal
        self.clubTypeID = clubTypeID
        self.idealOrder = idealOrder
        self.isActive = isActive
    }

    init(clubIdeal: ClubIdeal) {
        self.init(
            name: clubIdeal.name,
            ideal: clubIdeal.ideal ?? "",
            clubTypeID: clubIdeal.clubTypeID,
            idealOrder: clubIdeal.idealOrder,
            isActive: clubIdeal.isActive
        )
    }
}
