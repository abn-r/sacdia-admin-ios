import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Evidence Review stores")
@MainActor
struct EvidenceReviewStoreTests {
    @Test func queuePaginatesFiltersAndKeepsACompositeSelection() async {
        let repository = EvidenceReviewFixtureRepository()
        let store = makeQueue(repository: repository)

        await store.load()
        #expect(store.page == 1)
        #expect(store.total == 3)
        #expect(store.hasNextPage)
        #expect(store.selectedReviewID == nil)

        await store.loadNextPage()
        #expect(store.page == 2)
        #expect(store.hasPreviousPage)
        #expect(store.reviews.map(\.id) == [EvidenceReviewID(type: .class, value: 3)])

        await store.setTypeFilter(.honor)
        #expect(store.page == 1)
        #expect(store.reviews.map(\.id) == [EvidenceReviewID(type: .honor, value: 2)])
        #expect(store.selectedReviewID == nil)
        #expect(await repository.pendingCalls == 3)
    }

    @Test func queueClearsSelectionForRoleRevocationAndReportsOfflineReads() async {
        let repository = EvidenceReviewFixtureRepository()
        let store = makeQueue(repository: repository)
        await store.load()

        store.synchronize(authorization: .unavailable, networkAvailability: .online)
        #expect(store.selectedReviewID == nil)
        #expect(error(in: store.state)?.kind == .permission)

        let offlineStore = makeQueue(repository: repository, network: .offline)
        await offlineStore.load()
        #expect(error(in: offlineStore.state)?.kind == .network)
        #expect(await repository.pendingCalls == 1)
    }

    @Test func queueRestoresIdleStateWhenTheLoadIsCancelled() async {
        let repository = EvidenceReviewFixtureRepository(cancelPending: true)
        let store = makeQueue(repository: repository)

        await store.load()

        #expect(isIdle(store.state))
    }

    @Test func detailLoadsEvidenceAndHistoryConcurrentlyBeforeAChoiceCanBeConfirmed() async throws {
        let repository = EvidenceReviewFixtureRepository()
        let queue = makeQueue(repository: repository)
        await queue.load()
        let reviewID = try #require(queue.reviews.first?.id)
        queue.select(reviewID)
        let store = ReviewDetailStore(
            reviewID: reviewID,
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: .online,
            queueStore: queue
        )

        await store.load()
        #expect(store.detail?.id == reviewID)
        #expect(store.history.count == 1)
        #expect(await repository.detailCalls == 1)
        #expect(await repository.historyCalls == 1)
        #expect(store.requestApproval(comments: "Listo") == false)
        #expect(error(in: store.mutationState)?.kind == .invalidRequest)

        store.markEvidencePresented()
        #expect(store.requestApproval(comments: "  Listo  "))
        #expect(await repository.approveCalls == 0)
        #expect(store.proposedDecision == .approve(comments: "Listo"))
    }

    @Test func approvalAndRejectionValidateBeforeConfirmationAndSendOnlyOnce() async throws {
        let repository = EvidenceReviewFixtureRepository()
        let store = try await loadedDetailStore(repository: repository)

        #expect(store.requestApproval(comments: String(repeating: "x", count: 501)) == false)
        #expect(store.requestRejection(reason: "   ") == false)
        #expect(store.requestRejection(reason: String(repeating: "x", count: 1001)) == false)
        #expect(await repository.approveCalls == 0)
        #expect(await repository.rejectCalls == 0)

        #expect(store.requestRejection(reason: "  Falta la foto.  "))
        #expect(store.proposedDecision == .reject(reason: "Falta la foto."))
        #expect(await repository.rejectCalls == 0)
        #expect(await store.confirmDecision())
        #expect(await repository.rejectCalls == 1)
        #expect(await repository.lastRejectReason == "Falta la foto.")
    }

    @Test func failedDecisionDoesNotOptimisticallyRemoveQueueOrRetry() async throws {
        let repository = EvidenceReviewFixtureRepository(approveError: EvidenceReviewStoreError.invalidPage)
        let queue = makeQueue(repository: repository)
        await queue.load()
        let reviewID = try #require(queue.reviews.first?.id)
        queue.select(reviewID)
        let store = ReviewDetailStore(
            reviewID: reviewID,
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: .online,
            queueStore: queue
        )
        await store.load()
        store.markEvidencePresented()

        #expect(store.requestApproval(comments: nil))
        #expect(await store.confirmDecision() == false)
        #expect(await repository.approveCalls == 1)
        #expect(queue.reviews.contains(where: { $0.id == reviewID }))
        #expect(store.detail?.id == reviewID)
        #expect(error(in: store.mutationState)?.kind == .invalidRequest)
    }

    @Test func successClearsDetailAndUpdatesQueueOnlyAfterServerConfirmation() async throws {
        let repository = EvidenceReviewFixtureRepository()
        let queue = makeQueue(repository: repository)
        await queue.load()
        let reviewID = try #require(queue.reviews.first?.id)
        queue.select(reviewID)
        let store = ReviewDetailStore(
            reviewID: reviewID,
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: .online,
            queueStore: queue
        )
        await store.load()
        store.markEvidencePresented()
        #expect(store.requestApproval(comments: nil))
        #expect(queue.reviews.contains(where: { $0.id == reviewID }))

        #expect(await store.confirmDecision())
        #expect(store.detail?.id == reviewID)
        #expect(queue.reviews.contains(where: { $0.id == reviewID }))

        await store.finalizeConfirmedDecision()
        #expect(store.detail == nil)
        #expect(store.history.isEmpty)
        #expect(queue.reviews.contains(where: { $0.id == reviewID }) == false)
        #expect(queue.selectedReviewID == nil)
    }

    @Test func decisionOnTheLastItemOfAPageReturnsToAValidRefreshedPage() async throws {
        let repository = EvidenceReviewFixtureRepository()
        let queue = makeQueue(repository: repository)
        await queue.load()
        await queue.loadNextPage()
        let reviewID = try #require(queue.reviews.first?.id)
        queue.select(reviewID)
        #expect(queue.page == 2)

        let detail = ReviewDetailStore(
            reviewID: reviewID,
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: .online,
            queueStore: queue
        )
        await detail.load()
        detail.markEvidencePresented()
        #expect(detail.requestApproval(comments: nil))
        #expect(await detail.confirmDecision())
        await detail.finalizeConfirmedDecision()

        #expect(queue.page == 1)
        #expect(queue.reviews.map(\.id) == [
            EvidenceReviewID(type: .class, value: 1),
            EvidenceReviewID(type: .honor, value: 2)
        ])
        #expect(queue.hasNextPage == false)
    }

    @Test func offlineAndRevokedRolesBlockMutationsAndClearDetail() async throws {
        let repository = EvidenceReviewFixtureRepository()
        let store = try await loadedDetailStore(repository: repository)

        store.synchronize(authorization: reviewAuthorization, networkAvailability: .offline)
        #expect(store.requestApproval(comments: nil) == false)
        #expect(error(in: store.mutationState)?.kind == .network)
        #expect(await repository.approveCalls == 0)

        store.synchronize(authorization: .unavailable, networkAvailability: .online)
        #expect(store.detail == nil)
        #expect(store.history.isEmpty)
        #expect(store.proposedDecision == nil)
        #expect(error(in: store.detailState)?.kind == .permission)
    }

    private var reviewAuthorization: AuthorizationContext {
        AuthorizationContext(permissions: [], globalRoles: ["coordinator"])
    }

    private func makeQueue(
        repository: any EvidenceReviewRepository,
        network: NetworkAvailability = .online
    ) -> ReviewQueueStore {
        ReviewQueueStore(
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: network,
            limit: 2
        )
    }

    private func loadedDetailStore(
        repository: any EvidenceReviewRepository
    ) async throws -> ReviewDetailStore {
        let store = ReviewDetailStore(
            reviewID: EvidenceReviewID(type: .class, value: 1),
            repository: repository,
            authorization: reviewAuthorization,
            networkAvailability: .online
        )
        await store.load()
        store.markEvidencePresented()
        return store
    }
}

private actor EvidenceReviewFixtureRepository: EvidenceReviewRepository {
    private let approveError: APIError?
    private let cancelPending: Bool
    private var allItems: [EvidenceReviewItem] = [
        reviewItem(type: .class, value: 1),
        reviewItem(type: .honor, value: 2),
        reviewItem(type: .class, value: 3)
    ]

    private(set) var pendingCalls = 0
    private(set) var detailCalls = 0
    private(set) var historyCalls = 0
    private(set) var approveCalls = 0
    private(set) var rejectCalls = 0
    private(set) var lastRejectReason: String?

    init(approveError: APIError? = nil, cancelPending: Bool = false) {
        self.approveError = approveError
        self.cancelPending = cancelPending
    }

    func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage {
        pendingCalls += 1
        if cancelPending { throw CancellationError() }
        let filtered = type.map { expected in allItems.filter { $0.id.type == expected } } ?? allItems
        let start = max(0, (page - 1) * limit)
        let items = Array(filtered.dropFirst(start).prefix(limit))
        return EvidenceReviewPage(items: items, total: filtered.count, page: page, limit: limit)
    }

    func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail {
        detailCalls += 1
        return try reviewDetail(id: id)
    }

    func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry] {
        historyCalls += 1
        return [EvidenceReviewHistoryEntry(
            dto: EvidenceReviewHistoryEntryDTO(
                action: "submitted",
                performedByName: "Coordinadora",
                comment: nil,
                createdAt: Date(timeIntervalSinceReferenceDate: 0)
            ),
            reviewID: id
        )]
    }

    func approve(id: EvidenceReviewID, comments: String?) async throws {
        approveCalls += 1
        if let approveError { throw approveError }
        allItems.removeAll { $0.id == id }
    }

    func reject(id: EvidenceReviewID, reason: String) async throws {
        rejectCalls += 1
        lastRejectReason = reason
        allItems.removeAll { $0.id == id }
    }
}

private func reviewItem(type: EvidenceType, value: Int) -> EvidenceReviewItem {
    EvidenceReviewItem(dto: EvidenceItemDTO(
        id: value,
        type: type,
        status: "PENDING_REVIEW",
        memberName: "Miembro \(value)",
        memberIsDeleted: false,
        memberID: "member-\(value)",
        entityName: "Entidad \(value)",
        sectionName: "Sección",
        entityDescription: nil,
        moduleName: nil,
        fileCount: 1,
        submittedAt: Date(timeIntervalSinceReferenceDate: 0),
        validatedAt: nil,
        rejectionReason: nil
    ))
}

private func reviewDetail(id: EvidenceReviewID) throws -> EvidenceReviewDetail {
    let dto = try JSONDecoder.evidenceReview.decode(
        EvidenceReviewDetailDTO.self,
        from: Data("""
        {"id":\(id.value),"type":"\(id.type.rawValue)","status":"PENDING_REVIEW","member_name":"Miembro","member_is_deleted":false,"member_id":"member","entity_name":"Entidad","section_name":"Sección","entity_description":null,"module_name":null,"file_count":1,"submitted_at":"2026-07-23T00:00:00Z","validated_at":null,"rejection_reason":null,"files":[{"evidence_file_id":99,"file_url":"https://files.example/evidence.pdf","file_name":"evidence.pdf","file_type":"application/pdf","uploaded_at":"2026-07-23T00:00:00Z"}],"validated_by_name":null}
        """.utf8)
    )
    return try EvidenceReviewDetail(dto: dto)
}

private func error<Value: Sendable>(in state: LoadState<Value>) -> APIError? {
    switch state {
    case let .failed(error, _):
        error
    default:
        nil
    }
}

private func isIdle<Value: Sendable>(_ state: LoadState<Value>) -> Bool {
    if case .idle = state { return true }
    return false
}

private func error(in state: MutationState) -> APIError? {
    guard case let .failed(error) = state else { return nil }
    return error
}

private extension JSONDecoder {
    static var evidenceReview: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
