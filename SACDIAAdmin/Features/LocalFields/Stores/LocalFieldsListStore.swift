import Foundation
import Observation

@MainActor
@Observable
final class LocalFieldsListStore {
    let repository: any LocalFieldsRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[LocalField]> = .idle
    var query = ListQuery()
    var filters = LocalFieldListFilters()
    var unions: [LocalFieldUnionOption] = []
    var selectedLocalFieldID: LocalField.ID?
    var mutationState: MutationState = .idle
    var lookupError: APIError?
    var isLoadingLookups = false

    init(
        repository: any LocalFieldsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var localFields: [LocalField] {
        switch state {
        case let .loaded(localFields),
             let .loading(previous: .some(localFields)),
             let .failed(_, previous: .some(localFields)):
            localFields
        default:
            []
        }
    }

    var filteredLocalFields: [LocalField] {
        localFields.filter {
            query.matches([$0.name, $0.abbreviation])
        }
    }

    var canRead: Bool { authorization.can(.localFieldsRead) }
    var canLoadLookups: Bool { authorization.can(.unionsRead) }
    var canCreate: Bool {
        authorization.can(.localFieldsCreate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.can(.localFieldsUpdate)
            && canLoadLookups
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.can(.localFieldsDelete)
            && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedLocalFieldID = nil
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
                previous: localFields.isEmpty ? nil : localFields
            )
            return
        }

        state = .loading(
            previous: localFields.isEmpty ? nil : localFields
        )
        do {
            let result = try await repository.listLocalFields(
                filters: filters
            )
            apply(result)
        } catch is CancellationError {
            state = localFields.isEmpty
                ? .idle
                : .loaded(localFields)
            return
        } catch {
            state = .failed(
                mapLocalFieldsError(error),
                previous: localFields.isEmpty ? nil : localFields
            )
        }

        if canLoadLookups, unions.isEmpty || lookupError != nil {
            await loadLookups()
        }
    }

    func setUnionFilter(_ unionID: Int?) async {
        guard filters.unionID != unionID else { return }
        filters.unionID = unionID
        await load()
    }

    func deactivate(_ localField: LocalField) async -> Bool {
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
            _ = try await repository.deactivateLocalField(
                id: localField.id
            )
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapLocalFieldsError(error))
            return false
        }
    }

    func unionName(for unionID: Int) -> String {
        unions.first(where: { $0.id == unionID })?.name
            ?? String(localized: "Unión #\(unionID)")
    }

    private func loadLookups() async {
        isLoadingLookups = true
        lookupError = nil
        defer { isLoadingLookups = false }

        do {
            unions = try await repository.listUnionOptions()
                .sorted {
                    $0.name.localizedCaseInsensitiveCompare($1.name)
                        == .orderedAscending
                }
        } catch is CancellationError {
            return
        } catch {
            lookupError = mapLocalFieldsError(error)
        }
    }

    private func clearLookups() {
        unions = []
        lookupError = nil
        isLoadingLookups = false
    }

    private func apply(_ localFields: [LocalField]) {
        state = localFields.isEmpty
            ? .empty
            : .loaded(localFields)
        if let selectedLocalFieldID,
           localFields.contains(
               where: { $0.id == selectedLocalFieldID }
           ) {
            self.selectedLocalFieldID = selectedLocalFieldID
        } else {
            selectedLocalFieldID = nil
        }
    }
}

func mapLocalFieldsError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is LocalFieldsBoundaryError {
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
