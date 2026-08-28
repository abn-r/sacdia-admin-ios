import Foundation
import Observation

@MainActor
@Observable
final class ClubTypesListStore {
    let repository: any ClubTypesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[ClubType]> = .idle
    var query = ListQuery()
    var selectedClubTypeID: ClubType.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any ClubTypesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var clubTypes: [ClubType] {
        switch state {
        case let .loaded(clubTypes),
             let .loading(previous: .some(clubTypes)),
             let .failed(_, previous: .some(clubTypes)):
            clubTypes
        default:
            []
        }
    }

    var filteredClubTypes: [ClubType] {
        clubTypes.filter { query.matches([$0.name]) }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsRead) }
    var canCreate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsCreate)
            && authorization.isSuperAdmin
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsUpdate)
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsDelete)
            && authorization.isSuperAdmin
            && networkAvailability == .online
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedClubTypeID = nil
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
                previous: clubTypes.isEmpty ? nil : clubTypes
            )
            return
        }

        state = .loading(previous: clubTypes.isEmpty ? nil : clubTypes)
        do {
            apply(try await repository.listClubTypes())
        } catch is CancellationError {
            state = clubTypes.isEmpty ? .idle : .loaded(clubTypes)
        } catch {
            state = .failed(
                mapClubTypesError(error),
                previous: clubTypes.isEmpty ? nil : clubTypes
            )
        }
    }

    func deactivate(_ clubType: ClubType) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateClubType(id: clubType.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapClubTypesError(error))
            return false
        }
    }

    private func apply(_ clubTypes: [ClubType]) {
        state = clubTypes.isEmpty ? .empty : .loaded(clubTypes)
        if let selectedClubTypeID,
           clubTypes.contains(where: { $0.id == selectedClubTypeID }) {
            self.selectedClubTypeID = selectedClubTypeID
        } else {
            selectedClubTypeID = nil
        }
    }
}

func mapClubTypesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is ClubTypesBoundaryError {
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
