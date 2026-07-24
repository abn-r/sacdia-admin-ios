import Foundation
import Observation

@MainActor
@Observable
final class ReviewQueueStore {
    private let repository: any EvidenceReviewRepository
    private var loadTask: Task<Void, Never>?

    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var state: LoadState<EvidenceReviewPage> = .idle
    var typeFilter: EvidenceType?
    var page = 1
    var total = 0
    var limit: Int
    var selectedReviewID: EvidenceReviewID?

    init(
        repository: any EvidenceReviewRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability,
        limit: Int = 20
    ) {
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        self.limit = limit
    }

    var reviews: [EvidenceReviewItem] {
        switch state {
        case let .loaded(page), let .loading(previous: .some(page)), let .failed(_, previous: .some(page)):
            page.items
        default:
            []
        }
    }

    var canRead: Bool {
        authorization.canReviewEvidence
    }

    var hasNextPage: Bool {
        page * limit < total
    }

    var hasPreviousPage: Bool {
        page > 1
    }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability

        guard canRead else {
            cancelLoading()
            selectedReviewID = nil
            page = 1
            total = 0
            state = .failed(EvidenceReviewStoreError.permission, previous: nil)
            return
        }
    }

    func setTypeFilter(_ type: EvidenceType?) async {
        typeFilter = type
        selectedReviewID = nil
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

    func startLoading(page requestedPage: Int? = nil) {
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.load(page: requestedPage)
        }
    }

    func cancelLoading() {
        loadTask?.cancel()
        loadTask = nil

        if case let .loading(previous: .some(previous)) = state {
            state = .loaded(previous)
        } else if case .loading = state {
            state = .idle
        }
    }

    func select(_ reviewID: EvidenceReviewID?) {
        guard let reviewID else {
            selectedReviewID = nil
            return
        }
        guard canRead, reviews.contains(where: { $0.id == reviewID }) else {
            return
        }
        selectedReviewID = reviewID
    }

    /// Called only after the server confirms an approval or rejection.
    func removeReviewedItem(_ reviewID: EvidenceReviewID) async {
        let remaining = reviews.filter { $0.id != reviewID }
        guard remaining.count != reviews.count else { return }

        total = max(0, total - 1)
        selectedReviewID = selectedReviewID == reviewID ? nil : selectedReviewID
        if remaining.isEmpty, page > 1 {
            await load(page: page - 1)
            return
        }
        state = remaining.isEmpty
            ? .empty
            : .loaded(EvidenceReviewPage(items: remaining, total: total, page: page, limit: limit))
    }

    func load(page requestedPage: Int? = nil) async {
        guard canRead else {
            synchronize(authorization: authorization, networkAvailability: networkAvailability)
            return
        }
        guard networkAvailability == .online else {
            state = .failed(EvidenceReviewStoreError.offline, previous: currentPage)
            return
        }

        let targetPage = requestedPage ?? page
        guard targetPage >= 1 else {
            state = .failed(EvidenceReviewStoreError.invalidPage, previous: currentPage)
            return
        }

        let previous = currentPage
        state = .loading(previous: previous)

        do {
            let result = try await repository.pending(page: targetPage, limit: limit, type: typeFilter)
            guard !Task.isCancelled else {
                restore(previous)
                return
            }

            page = result.page
            total = result.total
            limit = result.limit
            state = result.items.isEmpty ? .empty : .loaded(result)
            if let selectedReviewID,
               result.items.contains(where: { $0.id == selectedReviewID }) {
                self.selectedReviewID = selectedReviewID
            } else {
                selectedReviewID = nil
            }
        } catch is CancellationError {
            restore(previous)
        } catch {
            state = .failed(EvidenceReviewStoreError.map(error), previous: previous)
        }
    }

    private var currentPage: EvidenceReviewPage? {
        switch state {
        case let .loaded(value), let .loading(previous: .some(value)), let .failed(_, previous: .some(value)):
            value
        default:
            nil
        }
    }

    private func restore(_ previous: EvidenceReviewPage?) {
        state = previous.map(LoadState.loaded) ?? .idle
    }
}
