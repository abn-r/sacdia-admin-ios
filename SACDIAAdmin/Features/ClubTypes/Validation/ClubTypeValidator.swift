import Foundation

enum ClubTypeValidator {
    static func validate(_ draft: ClubTypeDraft) -> [FormIssue] {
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

    static func normalized(_ draft: ClubTypeDraft) -> ClubTypeDraft {
        ClubTypeDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            isActive: draft.isActive
        )
    }
}
