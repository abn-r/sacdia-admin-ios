import Foundation
import Observation

@MainActor
@Observable
final class FinanceCategoryFormStore {
    private let repository: any FinanceCategoriesRepository
    private let financeCategoryID: FinanceCategory.ID?
    private let originalDraft: FinanceCategoryDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: FinanceCategoryDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        financeCategory: FinanceCategory?,
        repository: any FinanceCategoriesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        financeCategoryID = financeCategory?.id
        originalDraft = financeCategory.map(FinanceCategoryDraft.init(financeCategory:))
            ?? FinanceCategoryDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { financeCategoryID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = FinanceCategoryValidator.validate(FinanceCategoryValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Bool {
        mutationState = .validating
        touchedFields.insert("name")
        touchedFields.insert("type")
        touchedFields.insert("icon")
        let normalized = FinanceCategoryValidator.normalized(draft)
        issues = FinanceCategoryValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return false
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != FinanceCategoryValidator.normalized(originalDraft) else {
            draft = normalized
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
            if let financeCategoryID {
                _ = try await repository.updateFinanceCategory(
                    id: financeCategoryID,
                    draft: normalized,
                    original: FinanceCategoryValidator.normalized(originalDraft)
                )
            } else {
                _ = try await repository.createFinanceCategory(normalized)
            }
            draft = normalized
            mutationState = .succeeded
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            let apiError = mapFinanceCategoriesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return false
        }
    }

    private var isGlobalAdmin: Bool {
        !authorization.globalRoles.intersection(["admin", "super-admin"]).isEmpty
    }
}
