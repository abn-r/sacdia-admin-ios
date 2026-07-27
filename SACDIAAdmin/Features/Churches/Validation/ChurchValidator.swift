import Foundation

enum ChurchValidator {
    static func validate(_ draft: ChurchDraft) -> [FormIssue] {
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
        if (draft.districtID ?? 0) < 1 {
            issues.append(
                FormIssue(
                    field: "district_id",
                    message: String(localized: "Selecciona un distrito.")
                )
            )
        }
        return issues
    }

    static func normalized(_ draft: ChurchDraft) -> ChurchDraft {
        ChurchDraft(
            name: draft.name
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " "),
            districtID: draft.districtID,
            isActive: draft.isActive
        )
    }
}
