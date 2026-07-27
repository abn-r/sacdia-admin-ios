import Foundation
import Observation

@MainActor
@Observable
final class DistrictFormStore {
    private let repository: any DistrictsRepository
    private let districtID: District.ID?
    private let originalDraft: DistrictDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: DistrictDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(
        district: District?,
        repository: any DistrictsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        districtID = district?.id
        originalDraft = district.map(
            DistrictDraft.init(district:)
        ) ?? DistrictDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { districtID != nil }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = DistrictValidator.validate(
            DistrictValidator.normalized(draft)
        )
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> District? {
        mutationState = .validating
        touchedFields.formUnion([
            "name",
            "local_field_id"
        ])
        let normalized = DistrictValidator.normalized(draft)
        issues = DistrictValidator.validate(normalized)
        guard issues.isEmpty else {
            mutationState = .idle
            return nil
        }
        guard networkAvailability == .online else {
            mutationState = .failed(offlineError)
            return nil
        }

        let requiredPermission: Permission = isEditing
            ? .districtsUpdate
            : .districtsCreate
        guard authorization.can(requiredPermission),
              authorization.can(.localFieldsRead) else {
            mutationState = .failed(permissionError)
            return nil
        }

        mutationState = .saving
        do {
            let district: District
            if let districtID {
                district = try await repository.updateDistrict(
                    id: districtID,
                    draft: normalized
                )
            } else {
                district = try await repository.createDistrict(
                    normalized
                )
            }
            mutationState = .succeeded
            return district
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapDistrictsError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
