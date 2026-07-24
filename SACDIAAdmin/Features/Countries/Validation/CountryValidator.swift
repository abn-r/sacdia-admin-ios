import Foundation

enum CountryValidator {
    static func validate(_ draft: CountryDraft) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let abbreviation = draft.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines)

        if name.isEmpty { issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio."))) }
        if name.count > 50 { issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 50 caracteres."))) }
        if abbreviation.isEmpty { issues.append(FormIssue(field: "abbreviation", message: String(localized: "La abreviatura es obligatoria."))) }
        if abbreviation.count > 8 { issues.append(FormIssue(field: "abbreviation", message: String(localized: "La abreviatura no puede superar 8 caracteres."))) }
        return issues
    }

    static func normalized(_ draft: CountryDraft) -> CountryDraft {
        CountryDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            abbreviation: draft.abbreviation.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
            isActive: draft.isActive
        )
    }
}
