import Foundation
import Observation

@MainActor
@Observable
final class CamporeeEventTypesListStore {
    let repository: any CamporeeEventTypesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[CamporeeEventType]> = .idle
    var query = ListQuery()
    var selectedCamporeeEventTypeID: CamporeeEventType.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any CamporeeEventTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var camporeeEventTypes: [CamporeeEventType] {
        switch state {
        case let .loaded(camporeeEventTypes),
             let .loading(previous: .some(camporeeEventTypes)),
             let .failed(_, previous: .some(camporeeEventTypes)):
            camporeeEventTypes
        default:
            []
        }
    }

    var filteredCamporeeEventTypes: [CamporeeEventType] {
        camporeeEventTypes.filter { query.matches([$0.code, $0.name, $0.description ?? ""]) }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.camporeeEventTypesRead) }
    var canCreate: Bool {
        authorization.isGlobalAdmin && authorization.can(.camporeeEventTypesCreate) && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.isGlobalAdmin && authorization.can(.camporeeEventTypesUpdate) && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.isGlobalAdmin && authorization.can(.camporeeEventTypesDelete) && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedCamporeeEventTypeID = nil
            state = .failed(permissionError, previous: nil)
            mutationState = .idle
            return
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
                previous: camporeeEventTypes.isEmpty ? nil : camporeeEventTypes
            )
            return
        }

        state = .loading(previous: camporeeEventTypes.isEmpty ? nil : camporeeEventTypes)
        do {
            apply(try await repository.listCamporeeEventTypes())
        } catch is CancellationError {
            state = camporeeEventTypes.isEmpty ? .idle : .loaded(camporeeEventTypes)
        } catch {
            state = .failed(
                mapCamporeeEventTypesError(error),
                previous: camporeeEventTypes.isEmpty ? nil : camporeeEventTypes
            )
        }
    }

    func deactivate(_ camporeeEventType: CamporeeEventType) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateCamporeeEventType(id: camporeeEventType.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapCamporeeEventTypesError(error))
            return false
        }
    }

    private func apply(_ camporeeEventTypes: [CamporeeEventType]) {
        state = camporeeEventTypes.isEmpty ? .empty : .loaded(camporeeEventTypes)
        if let selectedCamporeeEventTypeID,
           camporeeEventTypes.contains(where: { $0.id == selectedCamporeeEventTypeID }) {
            self.selectedCamporeeEventTypeID = selectedCamporeeEventTypeID
        } else {
            selectedCamporeeEventTypeID = nil
        }
    }
}

func mapCamporeeEventTypesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is CamporeeEventTypesBoundaryError {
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
