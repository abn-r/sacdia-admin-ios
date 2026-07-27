import Foundation
import Observation

@MainActor
@Observable
final class UnionFormStore {
    private let repository: any UnionsRepository
    private let unionID: Union.ID?
    private let originalDraft: UnionDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: UnionDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        union: Union?,
        repository: any UnionsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        unionID = union?.id
        originalDraft = union.map(UnionDraft.init(union:)) ?? UnionDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { unionID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = UnionValidator.validate(UnionValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Union? {
        mutationState = .validating
        touchedFields.formUnion([
            "name",
            "abbreviation",
            "country_id",
            "division_id"
        ])
        let normalized = UnionValidator.normalized(draft)
        issues = UnionValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }

        let requiredPermission: Permission = isEditing ? .unionsUpdate : .unionsCreate
        guard authorization.can(requiredPermission), authorization.can(.countriesRead) else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let union: Union
            if let unionID {
                union = try await repository.updateUnion(id: unionID, draft: normalized)
            } else {
                union = try await repository.createUnion(normalized)
            }
            mutationState = .succeeded
            return union
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapUnionsError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
