import Foundation
import Observation

@MainActor
@Observable
final class DiseasesListStore {
    let repository: any DiseasesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Disease]> = .idle
    var query = ListQuery()
    var selectedDiseaseID: Disease.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any DiseasesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var diseases: [Disease] {
        switch state {
        case let .loaded(diseases),
             let .loading(previous: .some(diseases)),
             let .failed(_, previous: .some(diseases)):
            diseases
        default:
            []
        }
    }

    var filteredDiseases: [Disease] {
        diseases.filter { query.matches([$0.name, $0.description ?? ""]) }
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
            selectedDiseaseID = nil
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
                previous: diseases.isEmpty ? nil : diseases
            )
            return
        }

        state = .loading(previous: diseases.isEmpty ? nil : diseases)
        do {
            apply(try await repository.listDiseases())
        } catch is CancellationError {
            state = diseases.isEmpty ? .idle : .loaded(diseases)
        } catch {
            state = .failed(
                mapDiseasesError(error),
                previous: diseases.isEmpty ? nil : diseases
            )
        }
    }

    func deactivate(_ disease: Disease) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateDisease(id: disease.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapDiseasesError(error))
            return false
        }
    }

    private func apply(_ diseases: [Disease]) {
        state = diseases.isEmpty ? .empty : .loaded(diseases)
        if let selectedDiseaseID,
           diseases.contains(where: { $0.id == selectedDiseaseID }) {
            self.selectedDiseaseID = selectedDiseaseID
        } else {
            selectedDiseaseID = nil
        }
    }
}

func mapDiseasesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is DiseasesBoundaryError {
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
