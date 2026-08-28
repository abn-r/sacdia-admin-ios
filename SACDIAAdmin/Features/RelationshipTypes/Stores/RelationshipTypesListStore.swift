import Foundation
import Observation

@MainActor
@Observable
final class RelationshipTypesListStore {
    let repository: any RelationshipTypesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[RelationshipType]> = .idle
    var query = ListQuery()
    var selectedRelationshipTypeID: RelationshipType.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any RelationshipTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var relationshipTypes: [RelationshipType] {
        switch state {
        case let .loaded(relationshipTypes),
             let .loading(previous: .some(relationshipTypes)),
             let .failed(_, previous: .some(relationshipTypes)):
            relationshipTypes
        default:
            []
        }
    }

    var filteredRelationshipTypes: [RelationshipType] {
        relationshipTypes.filter { query.matches([$0.name, $0.description ?? ""]) }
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
            selectedRelationshipTypeID = nil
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
                previous: relationshipTypes.isEmpty ? nil : relationshipTypes
            )
            return
        }

        state = .loading(previous: relationshipTypes.isEmpty ? nil : relationshipTypes)
        do {
            apply(try await repository.listRelationshipTypes())
        } catch is CancellationError {
            state = relationshipTypes.isEmpty ? .idle : .loaded(relationshipTypes)
        } catch {
            state = .failed(
                mapRelationshipTypesError(error),
                previous: relationshipTypes.isEmpty ? nil : relationshipTypes
            )
        }
    }

    func deactivate(_ relationshipType: RelationshipType) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateRelationshipType(id: relationshipType.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapRelationshipTypesError(error))
            return false
        }
    }

    private func apply(_ relationshipTypes: [RelationshipType]) {
        state = relationshipTypes.isEmpty ? .empty : .loaded(relationshipTypes)
        if let selectedRelationshipTypeID,
           relationshipTypes.contains(where: { $0.id == selectedRelationshipTypeID }) {
            self.selectedRelationshipTypeID = selectedRelationshipTypeID
        } else {
            selectedRelationshipTypeID = nil
        }
    }
}

func mapRelationshipTypesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is RelationshipTypesBoundaryError {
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
