import Foundation

enum LocalFieldValidator {
    static func validate(_ draft: LocalFieldDraft) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        let abbreviation = draft.abbreviation.trimmingCharacters(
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
        if abbreviation.isEmpty {
            issues.append(
                FormIssue(
                    field: "abbreviation",
                    message: String(
                        localized: "La abreviatura es obligatoria."
                    )
                )
            )
        }
        if abbreviation.count > 8 {
            issues.append(
                FormIssue(
                    field: "abbreviation",
                    message: String(
                        localized: "La abreviatura no puede superar 8 caracteres."
                    )
                )
            )
        }
        if (draft.unionID ?? 0) < 1 {
            issues.append(
                FormIssue(
                    field: "union_id",
                    message: String(localized: "Selecciona una unión.")
                )
            )
        }
        return issues
    }

    static func normalized(_ draft: LocalFieldDraft) -> LocalFieldDraft {
        LocalFieldDraft(
            name: draft.name
                .split(whereSeparator: \.isWhitespace)
                .joined(separator: " "),
            abbreviation: draft.abbreviation
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .uppercased(),
            unionID: draft.unionID,
            isActive: draft.isActive
        )
    }
}
