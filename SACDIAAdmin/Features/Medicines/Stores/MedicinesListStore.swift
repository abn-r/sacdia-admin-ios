import Foundation
import Observation

@MainActor
@Observable
final class MedicinesListStore {
    let repository: any MedicinesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[Medicine]> = .idle
    var query = ListQuery()
    var selectedMedicineID: Medicine.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any MedicinesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var medicines: [Medicine] {
        switch state {
        case let .loaded(medicines),
             let .loading(previous: .some(medicines)),
             let .failed(_, previous: .some(medicines)):
            medicines
        default:
            []
        }
    }

    var filteredMedicines: [Medicine] {
        medicines.filter { query.matches([$0.name, $0.description ?? ""]) }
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
            selectedMedicineID = nil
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
                previous: medicines.isEmpty ? nil : medicines
            )
            return
        }

        state = .loading(previous: medicines.isEmpty ? nil : medicines)
        do {
            apply(try await repository.listMedicines())
        } catch is CancellationError {
            state = medicines.isEmpty ? .idle : .loaded(medicines)
        } catch {
            state = .failed(
                mapMedicinesError(error),
                previous: medicines.isEmpty ? nil : medicines
            )
        }
    }

    func deactivate(_ medicine: Medicine) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateMedicine(id: medicine.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapMedicinesError(error))
            return false
        }
    }

    private func apply(_ medicines: [Medicine]) {
        state = medicines.isEmpty ? .empty : .loaded(medicines)
        if let selectedMedicineID,
           medicines.contains(where: { $0.id == selectedMedicineID }) {
            self.selectedMedicineID = selectedMedicineID
        } else {
            selectedMedicineID = nil
        }
    }
}

func mapMedicinesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is MedicinesBoundaryError {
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
