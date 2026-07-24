import Foundation
import Observation

@MainActor
@Observable
final class CountryFormStore {
    private let repository: any CountriesRepository
    private let countryID: Country.ID?
    private let originalDraft: CountryDraft
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var draft: CountryDraft
    var issues: [FormIssue] = []
    var touchedFields = Set<String>()
    var mutationState: MutationState = .idle

    init(country: Country?, repository: any CountriesRepository, authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        countryID = country?.id
        originalDraft = country.map(CountryDraft.init(country:)) ?? CountryDraft()
        draft = originalDraft
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var isDirty: Bool { draft != originalDraft }
    var isEditing: Bool { countryID != nil }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    func validate(field: String) {
        touchedFields.insert(field)
        let all = CountryValidator.validate(CountryValidator.normalized(draft))
        issues.removeAll { $0.field == field }
        issues += all.filter { $0.field == field }
    }

    func issue(for field: String) -> FormIssue? {
        guard touchedFields.contains(field) else { return nil }
        return issues.first { $0.field == field }
    }

    func save() async -> Country? {
        mutationState = .validating
        touchedFields.formUnion(["name", "abbreviation"])
        let normalized = CountryValidator.normalized(draft)
        issues = CountryValidator.validate(normalized)
        guard issues.isEmpty else { mutationState = .idle; return nil }
        guard networkAvailability == .online else { mutationState = .failed(offlineError); return nil }
        guard isEditing ? authorization.can(.countriesUpdate) : authorization.can(.countriesCreate) else { mutationState = .failed(permissionError); return nil }
        mutationState = .saving
        do {
            let country: Country
            if let countryID {
                country = try await repository.updateCountry(id: countryID, draft: normalized)
            } else {
                country = try await repository.createCountry(normalized)
            }
            mutationState = .succeeded
            return country
        } catch is CancellationError {
            mutationState = .idle
            return nil
        } catch {
            let apiError = mapCountriesError(error)
            issues = apiError.fieldViolations.map(FormIssue.init)
            mutationState = .failed(apiError)
            return nil
        }
    }
}
