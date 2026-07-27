import Foundation
import Observation

@MainActor
@Observable
final class LocalFieldFormStore {
    private let repository: any LocalFieldsRepository
    private let localFieldID: LocalField.ID?
    private let originalDraft: LocalFieldDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: LocalFieldDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        localField: LocalField?,
        repository: any LocalFieldsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        localFieldID = localField?.id
        originalDraft = localField.map(
            LocalFieldDraft.init(localField:)
        ) ?? LocalFieldDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { localFieldID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = LocalFieldValidator.validate(
            LocalFieldValidator.normalized(draft)
        )
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> LocalField? {
        mutationState = .validating
        touchedFields.formUnion([
            "name",
            "abbreviation",
            "union_id"
        ])
        let normalized = LocalFieldValidator.normalized(draft)
        issues = LocalFieldValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }

        let requiredPermission: Permission = isEditing
            ? .localFieldsUpdate
            : .localFieldsCreate
        guard authorization.can(requiredPermission),
              authorization.can(.unionsRead) else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let localField: LocalField
            if let localFieldID {
                localField = try await repository.updateLocalField(
                    id: localFieldID,
                    draft: normalized
                )
            } else {
                localField = try await repository.createLocalField(
                    normalized
                )
            }
            mutationState = .succeeded
            return localField
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapLocalFieldsError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
