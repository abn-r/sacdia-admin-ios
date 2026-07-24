import Foundation
import Observation

@MainActor
@Observable
final class CountriesListStore {
    let repository: any CountriesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Country]> = .idle
    var query = ListQuery()
    var selectedCountryID: Country.ID?
    var mutationState: MutationState = .idle
    var isShowingCachedData = false

    init(repository: any CountriesRepository, authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var countries: [Country] {
        switch state {
        case let .loaded(countries), let .loading(previous: .some(countries)), let .failed(_, previous: .some(countries)):
            countries
        default:
            []
        }
    }

    var filteredCountries: [Country] { countries.filter { query.matches([$0.name, $0.abbreviation]) } }
    var canRead: Bool { authorization.can(.countriesRead) }
    var canCreate: Bool { authorization.can(.countriesCreate) && networkAvailability == .online }
    var canUpdate: Bool { authorization.can(.countriesUpdate) && networkAvailability == .online }
    var canDeactivate: Bool { authorization.can(.countriesDelete) && networkAvailability == .online }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedCountryID = nil
            state = .failed(permissionError, previous: nil)
            mutationState = .idle
            isShowingCachedData = false
            return
        }
    }

    func load() async {
        guard canRead else { synchronize(authorization: authorization, networkAvailability: networkAvailability); return }

        if let cachedCountries = await cachedRepository?.cachedCountries() {
            apply(cachedCountries)
            isShowingCachedData = true
        }

        guard networkAvailability == .online else {
            guard !countries.isEmpty else {
                state = .failed(offlineError, previous: nil)
                isShowingCachedData = false
                return
            }
            return
        }

        state = .loading(previous: countries.isEmpty ? nil : countries)
        do {
            let result = try await repository.listCountries()
            apply(result)
            isShowingCachedData = false
        } catch is CancellationError {
            state = countries.isEmpty ? .idle : .loaded(countries)
        } catch {
            state = .failed(mapCountriesError(error), previous: countries.isEmpty ? nil : countries)
        }
    }

    func deactivate(_ country: Country) async -> Bool {
        guard canDeactivate else { mutationState = .failed(networkAvailability == .offline ? offlineError : permissionError); return false }
        mutationState = .saving
        do {
            _ = try await repository.deactivateCountry(id: country.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapCountriesError(error))
            return false
        }
    }

    private var cachedRepository: (any CountriesReadCache)? {
        repository as? any CountriesReadCache
    }

    private func apply(_ countries: [Country]) {
        state = countries.isEmpty ? .empty : .loaded(countries)
        if let selectedCountryID, countries.contains(where: { $0.id == selectedCountryID }) {
            self.selectedCountryID = selectedCountryID
        } else {
            selectedCountryID = nil
        }
    }
}

let permissionError = APIError(kind: .permission, statusCode: 403, code: nil, message: String(localized: "No tienes permiso para realizar esta operación."), fieldViolations: [])
let offlineError = APIError(kind: .network, statusCode: nil, code: nil, message: String(localized: "Esta operación requiere conexión a internet."), fieldViolations: [])

func mapCountriesError(_ error: Error) -> APIError {
    if let error = error as? APIError { return error }
    if error is CountriesBoundaryError {
        return APIError(kind: .authentication, statusCode: nil, code: nil, message: String(localized: "La autenticación administrativa aún no está disponible para esta app."), fieldViolations: [])
    }
    return APIError.invalidResponse(message: String(localized: "No fue posible completar la operación."))
}
