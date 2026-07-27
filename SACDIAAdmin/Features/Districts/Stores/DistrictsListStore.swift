import Foundation
import Observation

@MainActor
@Observable
final class DistrictsListStore {
    let repository: any DistrictsRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[District]> = .idle
    var query = ListQuery()
    var filters = DistrictListFilters()
    var localFields: [DistrictLocalFieldOption] = []
    var selectedDistrictID: District.ID?
    var mutationState: MutationState = .idle
    var lookupError: APIError?
    var isLoadingLookups = false

    init(
        repository: any DistrictsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var districts: [District] {
        switch state {
        case let .loaded(districts),
             let .loading(previous: .some(districts)),
             let .failed(_, previous: .some(districts)):
            districts
        default:
            []
        }
    }

    var filteredDistricts: [District] {
        districts.filter {
            query.matches([$0.name])
        }
    }

    var canRead: Bool { authorization.can(.districtsRead) }
    var canLoadLookups: Bool { authorization.can(.localFieldsRead) }
    var canCreate: Bool {
        authorization.can(.districtsCreate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.can(.districtsUpdate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.can(.districtsDelete)
            && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedDistrictID = nil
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
            state = .failed(
                offlineError,
                previous: districts.isEmpty ? nil : districts
            )
            return
        }

        state = .loading(
            previous: districts.isEmpty ? nil : districts
        )
        do {
            let result = try await repository.listDistricts(
                filters: filters
            )
            apply(result)
        } catch is CancellationError {
            state = districts.isEmpty
                ? .idle
                : .loaded(districts)
            return
        } catch {
            state = .failed(
                mapDistrictsError(error),
                previous: districts.isEmpty ? nil : districts
            )
        }

        if canLoadLookups, localFields.isEmpty || lookupError != nil {
            await loadLookups()
        }
    }

    func setLocalFieldFilter(_ localFieldID: Int?) async {
        guard filters.localFieldID != localFieldID else { return }
        filters.localFieldID = localFieldID
        await load()
    }

    func deactivate(_ district: District) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline
                    ? offlineError
                    : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateDistrict(id: district.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapDistrictsError(error))
            return false
        }
    }

    func localFieldName(for localFieldID: Int) -> String {
        localFields.first(where: { $0.id == localFieldID })?.name
            ?? String(localized: "Campo local #\(localFieldID)")
    }

    private func loadLookups() async {
        isLoadingLookups = true
        lookupError = nil
        defer { isLoadingLookups = false }

        do {
            localFields = try await repository.listLocalFieldOptions()
                .sorted {
                    $0.name.localizedCaseInsensitiveCompare($1.name)
                        == .orderedAscending
                }
        } catch is CancellationError {
            return
        } catch {
            lookupError = mapDistrictsError(error)
        }
    }

    private func clearLookups() {
        localFields = []
        lookupError = nil
        isLoadingLookups = false
    }

    private func apply(_ districts: [District]) {
        state = districts.isEmpty
            ? .empty
            : .loaded(districts)
        if let selectedDistrictID,
           districts.contains(where: { $0.id == selectedDistrictID }) {
            self.selectedDistrictID = selectedDistrictID
        } else {
            selectedDistrictID = nil
        }
    }
}

func mapDistrictsError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is DistrictsBoundaryError {
        return APIError(
            kind: .authentication,
            statusCode: nil,
            code: nil,
            message: String(
                localized: "Configura una URL HTTPS válida de la API para continuar."
            ),
            fieldViolations: []
        )
    }
    return APIError.invalidResponse(
        message: String(
            localized: "No fue posible completar la operación."
        )
    )
}
