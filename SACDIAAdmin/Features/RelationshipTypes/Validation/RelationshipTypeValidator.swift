import Foundation

enum RelationshipTypeValidator {
    static func validate(_ draft: RelationshipTypeDraft) -> [FormIssue] {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return [
                FormIssue(
                    field: "name",
                    message: String(localized: "El nombre es obligatorio.")
                )
            ]
        }
        guard name.count <= 50 else {
            return [
                FormIssue(
                    field: "name",
                    message: String(localized: "El nombre no puede superar 50 caracteres.")
                )
            ]
        }
        return []
    }

    static func normalized(_ draft: RelationshipTypeDraft) -> RelationshipTypeDraft {
        RelationshipTypeDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
            isActive: draft.isActive
        )
    }
}
