import Foundation

struct RelationshipTypeDraft: Equatable, Sendable {
    var name: String
    var description: String
    var isActive: Bool

    init(name: String = "", description: String = "", isActive: Bool = true) {
        self.name = name
        self.description = description
        self.isActive = isActive
    }

    init(relationshipType: RelationshipType) {
        self.init(
            name: relationshipType.name,
            description: relationshipType.description ?? "",
            isActive: relationshipType.isActive
        )
    }
}
