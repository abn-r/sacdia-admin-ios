import Foundation
import Observation

@MainActor
@Observable
final class ActivityTypesListStore {
    let repository: any ActivityTypesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[ActivityType]> = .idle
    var query = ListQuery()
    var selectedActivityTypeID: ActivityType.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any ActivityTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var activityTypes: [ActivityType] {
        switch state {
        case let .loaded(activityTypes),
             let .loading(previous: .some(activityTypes)),
             let .failed(_, previous: .some(activityTypes)):
            activityTypes
        default:
            []
        }
    }

    var filteredActivityTypes: [ActivityType] {
        activityTypes.filter { query.matches([$0.code, $0.name, $0.description ?? ""]) }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsRead) }
    var canCreate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsCreate) && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsUpdate) && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsDelete) && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedActivityTypeID = nil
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
                previous: activityTypes.isEmpty ? nil : activityTypes
            )
            return
        }

        state = .loading(previous: activityTypes.isEmpty ? nil : activityTypes)
        do {
            apply(try await repository.listActivityTypes())
        } catch is CancellationError {
            state = activityTypes.isEmpty ? .idle : .loaded(activityTypes)
        } catch {
            state = .failed(
                mapActivityTypesError(error),
                previous: activityTypes.isEmpty ? nil : activityTypes
            )
        }
    }

    func deactivate(_ activityType: ActivityType) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateActivityType(id: activityType.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapActivityTypesError(error))
            return false
        }
    }

    private func apply(_ activityTypes: [ActivityType]) {
        state = activityTypes.isEmpty ? .empty : .loaded(activityTypes)
        if let selectedActivityTypeID,
           activityTypes.contains(where: { $0.id == selectedActivityTypeID }) {
            self.selectedActivityTypeID = selectedActivityTypeID
        } else {
            selectedActivityTypeID = nil
        }
    }
}

func mapActivityTypesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is ActivityTypesBoundaryError {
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
