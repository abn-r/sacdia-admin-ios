import Foundation
import Observation

@MainActor
@Observable
final class CamporeeEventTypeFormStore {
    private let repository: any CamporeeEventTypesRepository
    private let camporeeEventTypeID: CamporeeEventType.ID?
    private let originalDraft: CamporeeEventTypeDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: CamporeeEventTypeDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        camporeeEventType: CamporeeEventType?,
        repository: any CamporeeEventTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        camporeeEventTypeID = camporeeEventType?.id
        originalDraft = camporeeEventType.map(CamporeeEventTypeDraft.init(camporeeEventType:))
            ?? CamporeeEventTypeDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { camporeeEventTypeID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = CamporeeEventTypeValidator.validate(CamporeeEventTypeValidator.normalized(draft))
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
        touchedFields.insert("displayOrder")
        let normalized = CamporeeEventTypeValidator.normalized(draft)
        issues = CamporeeEventTypeValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return false
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != CamporeeEventTypeValidator.normalized(originalDraft) else {
            draft = normalized
            mutationState = .succeeded
            return true
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return false
        }
        guard isGlobalAdmin, authorization.can(isEditing ? CamporeeEventTypesPermissions.update : CamporeeEventTypesPermissions.create) else {
            mutationState = .failed(permissionError)
            return false
        }

        mutationState = .saving
        do {
            if let camporeeEventTypeID {
                _ = try await repository.updateCamporeeEventType(
                    id: camporeeEventTypeID,
                    draft: normalized,
                    original: CamporeeEventTypeValidator.normalized(originalDraft)
                )
            } else {
                _ = try await repository.createCamporeeEventType(normalized)
            }
            draft = normalized
            mutationState = .succeeded
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            let apiError = mapCamporeeEventTypesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return false
        }
    }

    private var isGlobalAdmin: Bool {
        !authorization.globalRoles.intersection(["admin", "super-admin"]).isEmpty
    }
}
