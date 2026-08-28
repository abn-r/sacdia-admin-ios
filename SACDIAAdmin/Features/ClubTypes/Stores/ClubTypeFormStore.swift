import Foundation
import Observation

@MainActor
@Observable
final class ClubTypeFormStore {
    private let repository: any ClubTypesRepository
    private let clubTypeID: ClubType.ID?
    private let originalDraft: ClubTypeDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: ClubTypeDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        clubType: ClubType?,
        repository: any ClubTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        clubTypeID = clubType?.id
        originalDraft = clubType.map(ClubTypeDraft.init(clubType:)) ?? ClubTypeDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { clubTypeID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = ClubTypeValidator.validate(ClubTypeValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> ClubType? {
        mutationState = .validating
        touchedFields.insert("name")
        let normalized = ClubTypeValidator.normalized(draft)
        issues = ClubTypeValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }

        let hasPermission = if isEditing {
            authorization.can(.catalogsUpdate)
        } else {
            authorization.can(.catalogsCreate) && authorization.isSuperAdmin
        }
        guard authorization.isGlobalAdmin, hasPermission else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let result: ClubType
            if let clubTypeID {
                result = try await repository.updateClubType(
                    id: clubTypeID,
                    draft: normalized
                )
            } else {
                result = try await repository.createClubType(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapClubTypesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
