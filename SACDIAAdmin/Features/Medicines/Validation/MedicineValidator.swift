import Foundation

enum MedicineValidator {
    static func validate(_ draft: MedicineDraft) -> [FormIssue] {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return [
                FormIssue(
                    field: "name",
                    message: String(localized: "El nombre es obligatorio.")
                )
            ]
        }
        guard name.count <= 100 else {
            return [
                FormIssue(
                    field: "name",
                    message: String(localized: "El nombre no puede superar 100 caracteres.")
                )
            ]
        }
        return []
    }

    static func normalized(_ draft: MedicineDraft) -> MedicineDraft {
        MedicineDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            description: draft.description.trimmingCharacters(in: .whitespacesAndNewlines),
            isActive: draft.isActive,
            translations: draft.translations.map {
                MedicineTranslationDraft(
                    locale: $0.locale,
                    name: $0.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
                    description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        )
    }
}
