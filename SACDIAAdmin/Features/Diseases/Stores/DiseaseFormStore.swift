import Foundation
import Observation

@MainActor
@Observable
final class DiseaseFormStore {
    private let repository: any DiseasesRepository
    private let diseaseID: Disease.ID?
    private let originalDraft: DiseaseDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: DiseaseDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        disease: Disease?,
        repository: any DiseasesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        diseaseID = disease?.id
        originalDraft = disease.map(DiseaseDraft.init(disease:))
            ?? DiseaseDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { diseaseID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = DiseaseValidator.validate(DiseaseValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Disease? {
        mutationState = .validating
        touchedFields.insert("name")
        let normalized = DiseaseValidator.normalized(draft)
        issues = DiseaseValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != DiseaseValidator.normalized(originalDraft) else {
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
            let result: Disease
            if let diseaseID {
                result = try await repository.updateDisease(
                    id: diseaseID,
                    draft: normalized,
                    original: DiseaseValidator.normalized(originalDraft)
                )
            } else {
                result = try await repository.createDisease(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapDiseasesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
