import Foundation
import Observation

@MainActor
@Observable
final class ChurchesListStore {
    let repository: any ChurchesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Church]> = .idle
    var query = ListQuery()
    var filters = ChurchListFilters()
    var districts: [ChurchDistrictOption] = []
    var selectedChurchID: Church.ID?
    var mutationState: MutationState = .idle
    var lookupError: APIError?
    var isLoadingLookups = false

    init(
        repository: any ChurchesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var churches: [Church] {
        switch state {
        case let .loaded(churches),
             let .loading(previous: .some(churches)),
             let .failed(_, previous: .some(churches)):
            churches
        default:
            []
        }
    }

    var filteredChurches: [Church] {
        churches.filter {
            query.matches([$0.name])
        }
    }

    var canRead: Bool { authorization.can(.churchesRead) }
    var canLoadLookups: Bool { authorization.can(.districtsRead) }
    var canCreate: Bool {
        authorization.can(.churchesCreate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.can(.churchesUpdate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.can(.churchesDelete)
            && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedChurchID = nil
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
                previous: churches.isEmpty ? nil : churches
            )
            return
        }

        state = .loading(
            previous: churches.isEmpty ? nil : churches
        )
        do {
            let result = try await repository.listChurches(
                filters: filters
            )
            apply(result)
        } catch is CancellationError {
            state = churches.isEmpty
                ? .idle
                : .loaded(churches)
            return
        } catch {
            state = .failed(
                mapChurchesError(error),
                previous: churches.isEmpty ? nil : churches
            )
        }

        if canLoadLookups, districts.isEmpty || lookupError != nil {
            await loadLookups()
        }
    }

    func setDistrictFilter(_ districtID: Int?) async {
        guard filters.districtID != districtID else { return }
        filters.districtID = districtID
        await load()
    }

    func deactivate(_ church: Church) async -> Bool {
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
            _ = try await repository.deactivateChurch(id: church.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapChurchesError(error))
            return false
        }
    }

    func districtName(for districtID: Int) -> String {
        districts.first(where: { $0.id == districtID })?.name
            ?? String(localized: "Distrito #\(districtID)")
    }

    private func loadLookups() async {
        isLoadingLookups = true
        lookupError = nil
        defer { isLoadingLookups = false }

        do {
            districts = try await repository.listDistrictOptions()
                .sorted {
                    $0.name.localizedCaseInsensitiveCompare($1.name)
                        == .orderedAscending
                }
        } catch is CancellationError {
            return
        } catch {
            lookupError = mapChurchesError(error)
        }
    }

    private func clearLookups() {
        districts = []
        lookupError = nil
        isLoadingLookups = false
    }

    private func apply(_ churches: [Church]) {
        state = churches.isEmpty
            ? .empty
            : .loaded(churches)
        if let selectedChurchID,
           churches.contains(where: { $0.id == selectedChurchID }) {
            self.selectedChurchID = selectedChurchID
        } else {
            selectedChurchID = nil
        }
    }
}

func mapChurchesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is ChurchesBoundaryError {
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
