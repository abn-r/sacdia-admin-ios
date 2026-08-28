import Foundation
import Observation

@MainActor
@Observable
final class InventoryCategoriesListStore {
    let repository: any InventoryCategoriesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[InventoryCategory]> = .idle
    var query = ListQuery()
    var selectedInventoryCategoryID: InventoryCategory.ID?
    var mutationState: MutationState = .idle

    init(repository: any InventoryCategoriesRepository, authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var inventoryCategories: [InventoryCategory] {
        switch state {
        case let .loaded(categories), let .loading(previous: .some(categories)), let .failed(_, previous: .some(categories)):
            categories
        default: []
        }
    }

    var filteredInventoryCategories: [InventoryCategory] {
        inventoryCategories.filter { query.matches([$0.name, String($0.icon)]) }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsRead) }
    var canCreate: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsCreate) && networkAvailability == .online }
    var canUpdate: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsUpdate) && networkAvailability == .online }
    var canDeactivate: Bool { authorization.isGlobalAdmin && authorization.can(.catalogsDelete) && networkAvailability == .online }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedInventoryCategoryID = nil
            state = .failed(permissionError, previous: nil)
            mutationState = .idle
            return
        }
    }

    func load() async {
        guard canRead else {
            synchronize(authorization: authorization, networkAvailability: networkAvailability)
            return
        }
        guard networkAvailability == .online else {
            state = .failed(offlineError, previous: inventoryCategories.isEmpty ? nil : inventoryCategories)
            return
        }

        state = .loading(previous: inventoryCategories.isEmpty ? nil : inventoryCategories)
        do {
            apply(try await repository.listInventoryCategories())
        } catch is CancellationError {
            state = inventoryCategories.isEmpty ? .idle : .loaded(inventoryCategories)
        } catch {
            state = .failed(mapInventoryCategoriesError(error), previous: inventoryCategories.isEmpty ? nil : inventoryCategories)
        }
    }

    func deactivate(_ inventoryCategory: InventoryCategory) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(networkAvailability == .offline ? offlineError : permissionError)
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateInventoryCategory(id: inventoryCategory.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapInventoryCategoriesError(error))
            return false
        }
    }

    private func apply(_ categories: [InventoryCategory]) {
        state = categories.isEmpty ? .empty : .loaded(categories)
        if let selectedInventoryCategoryID, categories.contains(where: { $0.id == selectedInventoryCategoryID }) {
            self.selectedInventoryCategoryID = selectedInventoryCategoryID
        } else {
            selectedInventoryCategoryID = nil
        }
    }
}

func mapInventoryCategoriesError(_ error: Error) -> APIError {
    if let error = error as? APIError { return error }
    if error is InventoryCategoriesBoundaryError {
        return APIError(kind: .authentication, statusCode: nil, code: nil, message: String(localized: "Configura una URL HTTPS válida de la API para continuar."), fieldViolations: [])
    }
    return APIError.invalidResponse(message: String(localized: "No fue posible completar la operación."))
}
