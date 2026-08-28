import Foundation
import Observation

@MainActor
@Observable
final class InventoryCategoryFormStore {
    private let repository: any InventoryCategoriesRepository
    private let inventoryCategoryID: InventoryCategory.ID?
    private let originalDraft: InventoryCategoryDraft
    private let originalIconText: String
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: InventoryCategoryDraft
    var iconText: String
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(inventoryCategory: InventoryCategory?, repository: any InventoryCategoriesRepository, authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        inventoryCategoryID = inventoryCategory?.id
        originalDraft = inventoryCategory.map(InventoryCategoryDraft.init(inventoryCategory:)) ?? InventoryCategoryDraft()
        draft = originalDraft
        originalIconText = originalDraft.icon.map(String.init) ?? ""
        iconText = originalIconText
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft || iconText != originalIconText }
    var isEditing: Bool { inventoryCategoryID != nil }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func updateIconText(_ value: String) {
        iconText = value
        if value.isEmpty {
            draft.icon = nil
        } else if let parsedIcon = Int(value) {
            draft.icon = parsedIcon
        }
        validate(field: "icon")
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = validationIssues(for: InventoryCategoryValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Bool {
        mutationState = .validating
        touchedFields.formUnion(["name", "icon"])
        let normalized = InventoryCategoryValidator.normalized(draft)
        issues = validationIssues(for: normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return false
        }
        guard !isEditing || normalized != InventoryCategoryValidator.normalized(originalDraft) else {
            draft = normalized
            iconText = normalized.icon.map(String.init) ?? ""
            mutationState = .succeeded
            return true
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return false
        }
        guard isGlobalAdmin, authorization.can(isEditing ? .catalogsUpdate : .catalogsCreate) else {
            mutationState = .failed(permissionError)
            return false
        }

        mutationState = .saving
        do {
            if let inventoryCategoryID {
                _ = try await repository.updateInventoryCategory(
                    id: inventoryCategoryID,
                    draft: normalized,
                    original: InventoryCategoryValidator.normalized(originalDraft)
                )
            } else {
                _ = try await repository.createInventoryCategory(normalized)
            }
            draft = normalized
            iconText = normalized.icon.map(String.init) ?? ""
            mutationState = .succeeded
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            let apiError = mapInventoryCategoriesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return false
        }
    }

    private func validationIssues(for draft: InventoryCategoryDraft) -> [FormIssue] {
        var result = InventoryCategoryValidator.validate(draft)
        if !iconText.isEmpty, Int(iconText) == nil {
            result.append(FormIssue(field: "icon", message: String(localized: "El icono debe ser un número igual o mayor a cero.")))
        }
        return result
    }

    private var isGlobalAdmin: Bool {
        !authorization.globalRoles.intersection(["admin", "super-admin"]).isEmpty
    }
}
