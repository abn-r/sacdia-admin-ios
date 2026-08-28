import Foundation
import Observation

@MainActor
@Observable
final class RelationshipTypeFormStore {
    private let repository: any RelationshipTypesRepository
    private let relationshipTypeID: RelationshipType.ID?
    private let originalDraft: RelationshipTypeDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: RelationshipTypeDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        relationshipType: RelationshipType?,
        repository: any RelationshipTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        relationshipTypeID = relationshipType?.id
        originalDraft = relationshipType.map(RelationshipTypeDraft.init(relationshipType:))
            ?? RelationshipTypeDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { relationshipTypeID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = RelationshipTypeValidator.validate(RelationshipTypeValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> RelationshipType? {
        mutationState = .validating
        touchedFields.insert("name")
        let normalized = RelationshipTypeValidator.normalized(draft)
        issues = RelationshipTypeValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != RelationshipTypeValidator.normalized(originalDraft) else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }
        guard authorization.isGlobalAdmin,
              authorization.can(isEditing ? .catalogsUpdate : .catalogsCreate) else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let result: RelationshipType
            if let relationshipTypeID {
                result = try await repository.updateRelationshipType(
                    id: relationshipTypeID,
                    draft: normalized,
                    original: originalDraft
                )
            } else {
                result = try await repository.createRelationshipType(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapRelationshipTypesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
