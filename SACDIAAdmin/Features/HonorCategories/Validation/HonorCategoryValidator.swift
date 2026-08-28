import Foundation

enum HonorCategoryValidator {
    static func validate(_ draft: HonorCategoryDraft) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio.")))
        } else if name.count > 100 {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 100 caracteres.")))
        }
        if let icon = draft.icon, icon < 0 {
            issues.append(FormIssue(field: "icon", message: String(localized: "El icono debe ser un número igual o mayor a cero.")))
        }
        return issues
    }

    static func normalized(_ draft: HonorCategoryDraft) -> HonorCategoryDraft {
        var normalized = draft
        normalized.name = draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        normalized.description = draft.description.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.translations = draft.translations.map { translation in
            HonorCategoryTranslationDraft(
                locale: translation.locale,
                name: translation.name.trimmingCharacters(in: .whitespacesAndNewlines),
                description: translation.description.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        return normalized
    }
}
