import Foundation
import Observation

@MainActor
@Observable
final class ClubIdealsListStore {
    let repository: any ClubIdealsRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[ClubIdeal]> = .idle
    var query = ListQuery()
    var selectedClubIdealID: ClubIdeal.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any ClubIdealsRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var clubIdeals: [ClubIdeal] {
        switch state {
        case let .loaded(clubIdeals),
             let .loading(previous: .some(clubIdeals)),
             let .failed(_, previous: .some(clubIdeals)):
            clubIdeals
        default:
            []
        }
    }

    var filteredClubIdeals: [ClubIdeal] {
        clubIdeals.filter {
            query.matches([$0.name, $0.ideal ?? "", String($0.idealOrder)])
        }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsRead) }
    var canCreate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsCreate)
            && authorization.isSuperAdmin
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.isGlobalAdmin && authorization.can(.catalogsUpdate) && networkAvailability == .online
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
            selectedClubIdealID = nil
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
            state = .failed(offlineError, previous: clubIdeals.isEmpty ? nil : clubIdeals)
            return
        }

        state = .loading(previous: clubIdeals.isEmpty ? nil : clubIdeals)
        do {
            apply(try await repository.listClubIdeals())
        } catch is CancellationError {
            state = clubIdeals.isEmpty ? .idle : .loaded(clubIdeals)
        } catch {
            state = .failed(
                mapClubIdealsError(error),
                previous: clubIdeals.isEmpty ? nil : clubIdeals
            )
        }
    }

    func deactivate(_ clubIdeal: ClubIdeal) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateClubIdeal(id: clubIdeal.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapClubIdealsError(error))
            return false
        }
    }

    private func apply(_ clubIdeals: [ClubIdeal]) {
        state = clubIdeals.isEmpty ? .empty : .loaded(clubIdeals)
        if let selectedClubIdealID,
           clubIdeals.contains(where: { $0.id == selectedClubIdealID }) {
            self.selectedClubIdealID = selectedClubIdealID
        } else {
            selectedClubIdealID = nil
        }
    }
}

func mapClubIdealsError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is ClubIdealsBoundaryError {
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
