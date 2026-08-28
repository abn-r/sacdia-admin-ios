import Foundation

enum ActivityTypeValidator {
    static func validate(_ draft: ActivityTypeDraft) -> [FormIssue] {
        let code = draft.code.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var issues: [FormIssue] = []
        if code.isEmpty {
            issues.append(FormIssue(
                field: "code",
                message: String(localized: "El código es obligatorio.")
            ))
        } else if code.count > 50 {
            issues.append(FormIssue(
                field: "code",
                message: String(localized: "El código no puede superar 50 caracteres.")
            ))
        }
        if name.isEmpty {
            issues.append(FormIssue(
                field: "name",
                message: String(localized: "El nombre es obligatorio.")
            ))
        } else if name.count > 100 {
            issues.append(FormIssue(
                field: "name",
                message: String(localized: "El nombre no puede superar 100 caracteres.")
            ))
        }
        return issues
    }

    static func normalized(_ draft: ActivityTypeDraft) -> ActivityTypeDraft {
        ActivityTypeDraft(
            code: draft.code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased(),
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
            isActive: draft.isActive,
            translations: draft.translations.map {
                ActivityTypeTranslationDraft(
                    locale: $0.locale,
                    name: $0.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
                    description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        )
    }
}
