import Foundation
import Observation

@MainActor
@Observable
final class UnionsListStore {
    let repository: any UnionsRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Union]> = .idle
    var query = ListQuery()
    var filters = UnionListFilters()
    var countries: [UnionCountryOption] = []
    var divisions: [UnionDivisionOption] = []
    var selectedUnionID: Union.ID?
    var mutationState: MutationState = .idle
    var lookupError: APIError?
    var isLoadingLookups = false

    init(
        repository: any UnionsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var unions: [Union] {
        switch state {
        case let .loaded(unions),
             let .loading(previous: .some(unions)),
             let .failed(_, previous: .some(unions)):
            unions
        default:
            []
        }
    }

    var filteredUnions: [Union] {
        unions.filter { query.matches([$0.name, $0.abbreviation]) }
    }

    var canRead: Bool { authorization.can(.unionsRead) }
    var canLoadLookups: Bool { authorization.can(.countriesRead) }
    var canCreate: Bool {
        authorization.can(.unionsCreate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.can(.unionsUpdate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.can(.unionsDelete)
            && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedUnionID = nil
            state = .failed(permissionError, previous: nil)
            mutationState = .idle
            clearLookups()
            return
        }
        if !canLoadLookups {
            clearLookups()
        }
    }

    func load() async {
        guard canRead else {
            synchronize(
                authorization: authorization,
                networkAvailability: networkAvailability
            )
            return
        }
        guard networkAvailability == .online else {
            state = .failed(offlineError, previous: unions.isEmpty ? nil : unions)
            return
        }

        state = .loading(previous: unions.isEmpty ? nil : unions)
        do {
            let result = try await repository.listUnions(filters: filters)
            apply(result)
        } catch is CancellationError {
            state = unions.isEmpty ? .idle : .loaded(unions)
            return
        } catch {
            state = .failed(
                mapUnionsError(error),
                previous: unions.isEmpty ? nil : unions
            )
        }

        if canLoadLookups, countries.isEmpty || divisions.isEmpty || lookupError != nil {
            await loadLookups()
        }
    }

    func setCountryFilter(_ countryID: Int?) async {
        guard filters.countryID != countryID else { return }
        filters.countryID = countryID
        await load()
    }

    func setDivisionFilter(_ divisionID: Int?) async {
        guard filters.divisionID != divisionID else { return }
        filters.divisionID = divisionID
        await load()
    }

    func deactivate(_ union: Union) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateUnion(id: union.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapUnionsError(error))
            return false
        }
    }

    func countryName(for countryID: Int) -> String {
        countries.first(where: { $0.id == countryID })?.name
            ?? String(localized: "País #\(countryID)")
    }

    func divisionName(for divisionID: Int) -> String {
        divisions.first(where: { $0.id == divisionID })?.name
            ?? String(localized: "División #\(divisionID)")
    }

    private func loadLookups() async {
        isLoadingLookups = true
        lookupError = nil
        defer { isLoadingLookups = false }

        do {
            async let countryOptions = repository.listCountryOptions()
            async let divisionOptions = repository.listDivisionOptions()
            let (countries, divisions) = try await (countryOptions, divisionOptions)
            self.countries = countries.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
            self.divisions = divisions.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        } catch is CancellationError {
            return
        } catch {
            lookupError = mapUnionsError(error)
        }
    }

    private func clearLookups() {
        countries = []
        divisions = []
        lookupError = nil
        isLoadingLookups = false
    }

    private func apply(_ unions: [Union]) {
        state = unions.isEmpty ? .empty : .loaded(unions)
        if let selectedUnionID,
           unions.contains(where: { $0.id == selectedUnionID }) {
            self.selectedUnionID = selectedUnionID
        } else {
            selectedUnionID = nil
        }
    }
}

func mapUnionsError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is UnionsBoundaryError {
        return APIError(
            kind: .authentication,
            statusCode: nil,
            code: nil,
            message: String(localized: "Configura una URL HTTPS válida de la API para continuar."),
            fieldViolations: []
        )
    }
    return APIError.invalidResponse(
        message: String(localized: "No fue posible completar la operación.")
    )
}
