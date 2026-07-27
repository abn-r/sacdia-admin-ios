import Foundation
import Observation

@MainActor
@Observable
final class ChurchFormStore {
    private let repository: any ChurchesRepository
    private let churchID: Church.ID?
    private let originalDraft: ChurchDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: ChurchDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        church: Church?,
        repository: any ChurchesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        churchID = church?.id
        originalDraft = church.map(
            ChurchDraft.init(church:)
        ) ?? ChurchDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { churchID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = ChurchValidator.validate(
            ChurchValidator.normalized(draft)
        )
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Church? {
        mutationState = .validating
        touchedFields.formUnion([
            "name",
            "district_id"
        ])
        let normalized = ChurchValidator.normalized(draft)
        issues = ChurchValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }

        let requiredPermission: Permission = isEditing
            ? .churchesUpdate
            : .churchesCreate
        guard authorization.can(requiredPermission),
              authorization.can(.districtsRead) else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let church: Church
            if let churchID {
                church = try await repository.updateChurch(
                    id: churchID,
                    draft: normalized
                )
            } else {
                church = try await repository.createChurch(
                    normalized
                )
            }
            mutationState = .succeeded
            return church
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapChurchesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
