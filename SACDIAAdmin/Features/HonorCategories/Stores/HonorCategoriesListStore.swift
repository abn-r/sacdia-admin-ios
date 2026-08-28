import Foundation
import Observation

@MainActor
@Observable
final class HonorCategoriesListStore {
    let repository: any HonorCategoriesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<HonorCategoryPage> = .idle
    var searchText = ""
    var page = 1
    var total = 0
    var limit: Int
    var selectedHonorCategoryID: HonorCategory.ID?
    var mutationState: MutationState = .idle
    private var loadGeneration = 0

    init(
        repository: any HonorCategoriesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability,
        limit: Int = 20
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        self.limit = min(max(limit, 1), 100)
    }

    var honorCategories: [HonorCategory] {
        switch state {
        case let .loaded(value),
             let .loading(previous: .some(value)),
             let .failed(_, previous: .some(value)):
            value.items
        default:
            []
        }
    }

    var canRead: Bool { authorization.isGlobalAdmin && authorization.can(.honorCategoriesRead) }
    var canCreate: Bool {
        authorization.isGlobalAdmin
            && authorization.can(.honorCategoriesCreate)
            && networkAvailability == .online
    }
    var canUpdate: Bool {
        authorization.isGlobalAdmin
            && authorization.can(.honorCategoriesUpdate)
            && networkAvailability == .online
    }
    var canDeactivate: Bool {
        authorization.isGlobalAdmin
            && authorization.can(.honorCategoriesDelete)
            && networkAvailability == .online
    }
    var hasNextPage: Bool { page * limit < total }
    var hasPreviousPage: Bool { page > 1 }
    var normalizedSearch: String? {
        let normalized = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return normalized.isEmpty ? nil : normalized
    }

    func synchronize(
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        guard canRead else {
            selectedHonorCategoryID = nil
            page = 1
            total = 0
            state = .failed(permissionError, previous: nil)
            mutationState = .idle
            return
        }
    }

    func submitSearch() async {
        selectedHonorCategoryID = nil
        await load(page: 1)
    }

    func refresh() async {
        await load(page: page)
    }

    func loadNextPage() async {
        guard hasNextPage else { return }
        await load(page: page + 1)
    }

    func loadPreviousPage() async {
        guard hasPreviousPage else { return }
        await load(page: page - 1)
    }

    func load(page requestedPage: Int? = nil) async {
        guard canRead else {
            synchronize(authorization: authorization, networkAvailability: networkAvailability)
            return
        }
        guard networkAvailability == .online else {
            state = .failed(offlineError, previous: currentPage)
            return
        }

        let targetPage = requestedPage ?? page
        guard targetPage >= 1 else {
            state = .failed(
                APIError.invalidRequest(message: String(localized: "La página solicitada no es válida.")),
                previous: currentPage
            )
            return
        }

        let previous = currentPage
        loadGeneration &+= 1
        let generation = loadGeneration
        state = .loading(previous: previous)
        do {
            let result = try await repository.listHonorCategories(
                page: targetPage,
                limit: limit,
                search: normalizedSearch
            )
            guard !Task.isCancelled, generation == loadGeneration else {
                return
            }
            page = result.page
            total = result.total
            limit = min(max(result.limit, 1), 100)
            state = result.items.isEmpty ? .empty : .loaded(result)
            if let selectedHonorCategoryID,
               result.items.contains(where: { $0.id == selectedHonorCategoryID }) {
                self.selectedHonorCategoryID = selectedHonorCategoryID
            } else {
                selectedHonorCategoryID = nil
            }
        } catch is CancellationError {
            guard generation == loadGeneration else { return }
            state = previous.map(LoadState.loaded) ?? .idle
        } catch {
            guard generation == loadGeneration else { return }
            state = .failed(mapHonorCategoriesError(error), previous: previous)
        }
    }

    func deactivate(_ honorCategory: HonorCategory) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(networkAvailability == .offline ? offlineError : permissionError)
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateHonorCategory(id: honorCategory.id)
            mutationState = .succeeded
            await refresh()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapHonorCategoriesError(error))
            return false
        }
    }

    private var currentPage: HonorCategoryPage? {
        switch state {
        case let .loaded(value),
             let .loading(previous: .some(value)),
             let .failed(_, previous: .some(value)):
            value
        default:
            nil
        }
    }
}

func mapHonorCategoriesError(_ error: Error) -> APIError {
    if let error = error as? APIError { return error }
    if error is HonorCategoriesBoundaryError {
        return APIError(
            kind: .authentication,
            statusCode: nil,
            code: nil,
            message: String(localized: "Configura una URL HTTPS válida de la API para continuar."),
            fieldViolations: []
        )
    }
    return APIError.invalidResponse(message: String(localized: "No fue posible completar la operación."))
}
