import Foundation
import Observation

@MainActor
@Observable
final class ActivityTypeFormStore {
    private let repository: any ActivityTypesRepository
    private let activityTypeID: ActivityType.ID?
    private let originalDraft: ActivityTypeDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: ActivityTypeDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        activityType: ActivityType?,
        repository: any ActivityTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        activityTypeID = activityType?.id
        originalDraft = activityType.map(ActivityTypeDraft.init(activityType:))
            ?? ActivityTypeDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { activityTypeID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = ActivityTypeValidator.validate(ActivityTypeValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Bool {
        mutationState = .validating
        touchedFields.insert("code")
        touchedFields.insert("name")
        let normalized = ActivityTypeValidator.normalized(draft)
        issues = ActivityTypeValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return false
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != ActivityTypeValidator.normalized(originalDraft) else {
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
            if let activityTypeID {
                _ = try await repository.updateActivityType(
                    id: activityTypeID,
                    draft: normalized,
                    original: ActivityTypeValidator.normalized(originalDraft)
                )
            } else {
                _ = try await repository.createActivityType(normalized)
            }
            draft = normalized
            mutationState = .succeeded
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            let apiError = mapActivityTypesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return false
        }
    }

    private var isGlobalAdmin: Bool {
        !authorization.globalRoles.intersection(["admin", "super-admin"]).isEmpty
    }
}
