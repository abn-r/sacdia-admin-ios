import Foundation

enum CamporeeEventTypeValidator {
    static func validate(_ draft: CamporeeEventTypeDraft) -> [FormIssue] {
        let code = draft.code.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var issues: [FormIssue] = []

        if code.isEmpty {
            issues.append(FormIssue(field: "code", message: String(localized: "El código es obligatorio.")))
        } else if code.count > 40 {
            issues.append(FormIssue(field: "code", message: String(localized: "El código no puede superar 40 caracteres.")))
        }

        if name.isEmpty {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio.")))
        } else if name.count > 100 {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 100 caracteres.")))
        }

        if let displayOrder = draft.displayOrder, displayOrder < 0 {
            issues.append(FormIssue(field: "displayOrder", message: String(localized: "El orden debe ser igual o mayor a cero.")))
        }
        return issues
    }

    static func normalized(_ draft: CamporeeEventTypeDraft) -> CamporeeEventTypeDraft {
        CamporeeEventTypeDraft(
            code: draft.code.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
            displayOrder: draft.displayOrder,
            isActive: draft.isActive,
            translations: draft.translations.map {
                CamporeeEventTypeTranslationDraft(
                    locale: $0.locale,
                    name: $0.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
                    description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        )
    }
}
