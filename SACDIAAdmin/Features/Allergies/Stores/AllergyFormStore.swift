import Foundation
import Observation

@MainActor
@Observable
final class AllergyFormStore {
    private let repository: any AllergiesRepository
    private let allergyID: Allergy.ID?
    private let originalDraft: AllergyDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: AllergyDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        allergy: Allergy?,
        repository: any AllergiesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        allergyID = allergy?.id
        originalDraft = allergy.map(AllergyDraft.init(allergy:))
            ?? AllergyDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { allergyID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = AllergyValidator.validate(AllergyValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Allergy? {
        mutationState = .validating
        touchedFields.insert("name")
        let normalized = AllergyValidator.normalized(draft)
        issues = AllergyValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != AllergyValidator.normalized(originalDraft) else {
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
            let result: Allergy
            if let allergyID {
                result = try await repository.updateAllergy(
                    id: allergyID,
                    draft: normalized,
                    original: AllergyValidator.normalized(originalDraft)
                )
            } else {
                result = try await repository.createAllergy(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapAllergiesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
