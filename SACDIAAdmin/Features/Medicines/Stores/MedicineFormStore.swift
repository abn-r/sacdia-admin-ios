import Foundation
import Observation

@MainActor
@Observable
final class MedicineFormStore {
    private let repository: any MedicinesRepository
    private let medicineID: Medicine.ID?
    private let originalDraft: MedicineDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: MedicineDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        medicine: Medicine?,
        repository: any MedicinesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        medicineID = medicine?.id
        originalDraft = medicine.map(MedicineDraft.init(medicine:))
            ?? MedicineDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { medicineID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = MedicineValidator.validate(MedicineValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Medicine? {
        mutationState = .validating
        touchedFields.insert("name")
        let normalized = MedicineValidator.normalized(draft)
        issues = MedicineValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        // A PATCH without a changed field is semantically ambiguous and has no
        // user-visible result, so do not issue it from an edit form.
        guard !isEditing || normalized != MedicineValidator.normalized(originalDraft) else {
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
            let result: Medicine
            if let medicineID {
                result = try await repository.updateMedicine(
                    id: medicineID,
                    draft: normalized,
                    original: MedicineValidator.normalized(originalDraft)
                )
            } else {
                result = try await repository.createMedicine(normalized)
            }
            mutationState = .succeeded
            return result
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapMedicinesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
