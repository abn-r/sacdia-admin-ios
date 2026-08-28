import Foundation
import Observation

@MainActor
@Observable
final class FinanceCategoriesListStore {
    let repository: any FinanceCategoriesRepository
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<[FinanceCategory]> = .idle
    var query = ListQuery()
    var selectedFinanceCategoryID: FinanceCategory.ID?
    var mutationState: MutationState = .idle

    init(
        repository: any FinanceCategoriesRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
    }

    var financeCategories: [FinanceCategory] {
        switch state {
        case let .loaded(financeCategories),
             let .loading(previous: .some(financeCategories)),
             let .failed(_, previous: .some(financeCategories)):
            financeCategories
        default:
            []
        }
    }

    var filteredFinanceCategories: [FinanceCategory] {
        financeCategories.filter { query.matches([$0.name, $0.description ?? "", $0.typeTitle, String($0.icon)]) }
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
            selectedFinanceCategoryID = nil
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
                previous: financeCategories.isEmpty ? nil : financeCategories
            )
            return
        }

        state = .loading(previous: financeCategories.isEmpty ? nil : financeCategories)
        do {
            apply(try await repository.listFinanceCategories())
        } catch is CancellationError {
            state = financeCategories.isEmpty ? .idle : .loaded(financeCategories)
        } catch {
            state = .failed(
                mapFinanceCategoriesError(error),
                previous: financeCategories.isEmpty ? nil : financeCategories
            )
        }
    }

    func deactivate(_ financeCategory: FinanceCategory) async -> Bool {
        guard canDeactivate else {
            mutationState = .failed(
                networkAvailability == .offline ? offlineError : permissionError
            )
            return false
        }
        mutationState = .saving
        do {
            _ = try await repository.deactivateFinanceCategory(id: financeCategory.id)
            mutationState = .succeeded
            await load()
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(mapFinanceCategoriesError(error))
            return false
        }
    }

    private func apply(_ financeCategories: [FinanceCategory]) {
        state = financeCategories.isEmpty ? .empty : .loaded(financeCategories)
        if let selectedFinanceCategoryID,
           financeCategories.contains(where: { $0.id == selectedFinanceCategoryID }) {
            self.selectedFinanceCategoryID = selectedFinanceCategoryID
        } else {
            selectedFinanceCategoryID = nil
        }
    }
}

func mapFinanceCategoriesError(_ error: Error) -> APIError {
    if let error = error as? APIError {
        return error
    }
    if error is FinanceCategoriesBoundaryError {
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
