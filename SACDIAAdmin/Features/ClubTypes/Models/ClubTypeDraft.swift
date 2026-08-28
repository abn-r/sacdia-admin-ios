import Foundation

struct ClubTypeDraft: Equatable, Sendable {
    var name: String
    var isActive: Bool

    init(name: String = "", isActive: Bool = true) {
        self.name = name
        self.isActive = isActive
    }

    init(clubType: ClubType) {
        self.init(name: clubType.name, isActive: clubType.isActive)
    }
}
