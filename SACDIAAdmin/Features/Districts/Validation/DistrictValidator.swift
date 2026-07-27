import Foundation

enum DistrictValidator {
    static func validate(_ draft: DistrictDraft) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        if name.isEmpty {
            issues.append(
                FormIssue(
                    field: "name",
                    message: String(localized: "El nombre es obligatorio.")
                )
            )
        }
        if name.count > 50 {
            issues.append(
                FormIssue(
                    field: "name",
                    message: String(
                        localized: "El nombre no puede superar 50 caracteres."
                    )
                )
            )
        }
        if (draft.localFieldID ?? 0) < 1 {
            issues.append(
                FormIssue(
                    field: "local_field_id",
                    message: String(localized: "Selecciona un campo local.")
                )
            )
        }
        return issues
    }

    static func normalized(_ draft: DistrictDraft) -> DistrictDraft {
        DistrictDraft(
            name: draft.name
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " "),
            localFieldID: draft.localFieldID,
            isActive: draft.isActive
        )
    }
}
