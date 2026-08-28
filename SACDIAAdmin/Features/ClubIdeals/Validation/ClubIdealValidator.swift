import Foundation

enum ClubIdealValidator {
    static func validate(_ draft: ClubIdealDraft, isEditing: Bool) -> [FormIssue] {
        var issues: [FormIssue] = []
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let ideal = draft.ideal.trimmingCharacters(in: .whitespacesAndNewlines)

        if name.isEmpty {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre es obligatorio.")))
        } else if name.count > 50 {
            issues.append(FormIssue(field: "name", message: String(localized: "El nombre no puede superar 50 caracteres.")))
        }

        if ideal.count > 5_000 {
            issues.append(FormIssue(field: "ideal", message: String(localized: "El texto del ideal no puede superar 5000 caracteres.")))
        }

        if draft.idealOrder == nil || (draft.idealOrder ?? 0) < 1 {
            issues.append(FormIssue(field: "ideal_order", message: String(localized: "El orden debe ser al menos 1.")))
        }

        if !isEditing, (draft.clubTypeID == nil || (draft.clubTypeID ?? 0) < 1) {
            issues.append(FormIssue(field: "club_type_id", message: String(localized: "Selecciona un tipo de club.")))
        }
        return issues
    }

    static func normalized(_ draft: ClubIdealDraft) -> ClubIdealDraft {
        ClubIdealDraft(
            name: draft.name.split(whereSeparator: \.isWhitespace).joined(separator: " "),
            ideal: draft.ideal.trimmingCharacters(in: .whitespacesAndNewlines),
            clubTypeID: draft.clubTypeID,
            idealOrder: draft.idealOrder,
            isActive: draft.isActive
        )
    }
}
