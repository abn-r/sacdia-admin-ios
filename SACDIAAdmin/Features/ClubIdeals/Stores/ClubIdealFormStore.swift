import Foundation
import Observation

@MainActor
@Observable
final class ClubIdealFormStore {
    private let repository: any ClubIdealsRepository
    private let clubIdealID: ClubIdeal.ID?
    private let originalDraft: ClubIdealDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: ClubIdealDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        clubIdeal: ClubIdeal?,
        repository: any ClubIdealsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        clubIdealID = clubIdeal?.id
        originalDraft = clubIdeal.map(ClubIdealDraft.init(clubIdeal:)) ?? ClubIdealDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { clubIdealID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = ClubIdealValidator.validate(
            ClubIdealValidator.normalized(draft),
            isEditing: isEditing
        )
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> ClubIdeal? {
        mutationState = .validating
        touchedFields.formUnion(["name", "ideal", "club_type_id", "ideal_order"])
        let normalized = ClubIdealValidator.normalized(draft)
        issues = ClubIdealValidator.validate(normalized, isEditing: isEditing)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }
        guard authorization.isGlobalAdmin else {
            mutationState = .failed(permissionError)
            return nil
        }

        let hasPermission = if isEditing {
            authorization.can(.catalogsUpdate)
        } else {
            authorization.can(.catalogsCreate) && authorization.isSuperAdmin
        }
        guard hasPermission else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let result: ClubIdeal
            if let clubIdealID {
                result = try await repository.updateClubIdeal(
                    id: clubIdealID,
                    draft: normalized,
                    original: originalDraft
                )
            } else {
                result = try await repository.createClubIdeal(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapClubIdealsError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
