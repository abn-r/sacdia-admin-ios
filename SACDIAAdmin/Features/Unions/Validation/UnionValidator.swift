import Foundation

enum UnionValidator {
    static func validate(_ draft: UnionDraft) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let abbreviation = draft.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines)

        if name.isEmpty {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio.")))
        }
        if name.count > 50 {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 50 caracteres.")))
        }
        if abbreviation.isEmpty {
            issues.append(FormIssue(field: "abbreviation", message: String(localized: "La abreviatura es obligatoria.")))
        }
        if abbreviation.count > 8 {
            issues.append(FormIssue(field: "abbreviation", message: String(localized: "La abreviatura no puede superar 8 caracteres.")))
        }
        if (draft.countryID ?? 0) < 1 {
            issues.append(FormIssue(field: "country_id", message: String(localized: "Selecciona un país.")))
        }
        if (draft.divisionID ?? 0) < 1 {
            issues.append(FormIssue(field: "division_id", message: String(localized: "Selecciona una división.")))
        }
        return issues
    }

    static func normalized(_ draft: UnionDraft) -> UnionDraft {
        UnionDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            abbreviation: draft.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
            countryID: draft.countryID,
            divisionID: draft.divisionID,
            isActive: draft.isActive
        )
    }
}
