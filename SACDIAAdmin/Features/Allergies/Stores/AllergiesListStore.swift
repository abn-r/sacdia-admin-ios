import Foundation
import Observation

@MainActor
@Observable
final class AllergiesListStore {
    let repository: any AllergiesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Allergy]> = .idle
    var query = ListQuery()
    var selectedAllergyID: Allergy.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any AllergiesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var allergies: [Allergy] {
        switch state {
        case let .loaded(allergies),
             let .loading(previous: .some(allergies)),
             let .failed(_, previous: .some(allergies)):
            allergies
        default:
            []
        }
    }

    var filteredAllergies: [Allergy] {
        allergies.filter { query.matches([$0.name, $0.description ?? ""]) }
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
            selectedAllergyID = nil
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
                previous: allergies.isEmpty ? nil : allergies
            )
            return
        }

        state = .loading(previous: allergies.isEmpty ? nil : allergies)
        do {
            apply(try await repository.listAllergies())
        } catch is CancellationError {
            state = allergies.isEmpty ? .idle : .loaded(allergies)
        } catch {
            state = .failed(
                mapAllergiesError(error),
                previous: allergies.isEmpty ? nil : allergies
            )
        }
    }

    func deactivate(_ allergy: Allergy) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateAllergy(id: allergy.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapAllergiesError(error))
            return false
        }
    }

    private func apply(_ allergies: [Allergy]) {
        state = allergies.isEmpty ? .empty : .loaded(allergies)
        if let selectedAllergyID,
           allergies.contains(where: { $0.id == selectedAllergyID }) {
            self.selectedAllergyID = selectedAllergyID
        } else {
            selectedAllergyID = nil
        }
    }
}

func mapAllergiesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is AllergiesBoundaryError {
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
