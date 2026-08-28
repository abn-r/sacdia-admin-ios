import Foundation

enum InventoryCategoryValidator {
    static func validate(_ draft: InventoryCategoryDraft) -> [FormIssue] {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        var issues: [FormIssue] = []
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

    static func normalized(_ draft: InventoryCategoryDraft) -> InventoryCategoryDraft {
        InventoryCategoryDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            icon: draft.icon == 0 ? nil : draft.icon,
            isActive: draft.isActive,
            translations: draft.translations.map {
                InventoryCategoryTranslationDraft(
                    locale: $0.locale,
                    name: $0.name.split(whereSeparator: \.isWhitespace).joined(separator: " ")
                )
            }
        )
    }
}
