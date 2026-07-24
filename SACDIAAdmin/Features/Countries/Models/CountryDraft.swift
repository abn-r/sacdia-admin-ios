import Foundation

struct CountryDraft: Equatable, Sendable {
    var name: String
    var abbreviation: String
    var isActive: Bool

    init(name: String = "", abbreviation: String = "", isActive: Bool = true) {
        self.name = name
        self.abbreviation = abbreviation
        self.isActive = isActive
    }

    init(country: Country) {
        self.init(name: country.name, abbreviation: country.abbreviation, isActive: country.isActive)
    }
}
