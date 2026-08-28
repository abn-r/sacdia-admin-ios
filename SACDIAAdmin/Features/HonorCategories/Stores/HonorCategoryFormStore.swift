import Foundation
import Observation

@MainActor
@Observable
final class HonorCategoryFormStore {
    private let repository: any HonorCategoriesRepository
    private let honorCategoryID: HonorCategory.ID?
    private let originalDraft: HonorCategoryDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: HonorCategoryDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        honorCategory: HonorCategory?,
        repository: any HonorCategoriesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        honorCategoryID = honorCategory?.id
        originalDraft = honorCategory.map(HonorCategoryDraft.init(honorCategory:)) ?? HonorCategoryDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { honorCategoryID != nil }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = HonorCategoryValidator.validate(HonorCategoryValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> HonorCategory? {
        mutationState = .validating
        touchedFields.formUnion(["name", "icon"])
        let normalized = HonorCategoryValidator.normalized(draft)
        issues = HonorCategoryValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }
        let requiredPermission = Permission(rawValue: isEditing ? "honor_categories:update" : "honor_categories:create")
        let hasGlobalAdminRole = !authorization.globalRoles.intersection(["admin", "super-admin"]).isEmpty
        guard hasGlobalAdminRole, authorization.can(requiredPermission) else {
            mutationState = .failed(permissionError)
            return nil
        }

        if isEditing, normalized == originalDraft {
            mutationState = .succeeded
            return nil
        }

        mutationState = .saving
        do {
            let result: HonorCategory
            if let honorCategoryID {
                result = try await repository.updateHonorCategory(
                    id: honorCategoryID,
                    draft: normalized,
                    original: originalDraft
                )
            } else {
                result = try await repository.createHonorCategory(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapHonorCategoriesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
