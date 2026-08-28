import Foundation

enum FinanceCategoryValidator {
    static func validate(_ draft: FinanceCategoryDraft) -> [FormIssue] {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var issues: [FormIssue] = []
        if name.isEmpty {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio.")))
        } else if name.count > 100 {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 100 caracteres.")))
        }
        if FinanceCategoryType(rawValue: draft.type) == nil {
            issues.append(FormIssue(field: "type", message: String(localized: "Selecciona ingreso o egreso.")))
        }
        if let icon = draft.icon, icon < 0 {
            issues.append(FormIssue(field: "icon", message: String(localized: "El icono debe ser un número igual o mayor a cero.")))
        }
        return issues
    }

    static func normalized(_ draft: FinanceCategoryDraft) -> FinanceCategoryDraft {
        FinanceCategoryDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
            type: draft.type,
            // The backend persists 0 as its default icon. Canonicalizing it
            // to nil keeps a cleared optional field from creating a no-op PATCH.
            icon: draft.icon == 0 ? nil : draft.icon,
            isActive: draft.isActive,
            translations: draft.translations.map {
                FinanceCategoryTranslationDraft(
                    locale: $0.locale,
                    name: $0.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
                    description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        )
    }
}
