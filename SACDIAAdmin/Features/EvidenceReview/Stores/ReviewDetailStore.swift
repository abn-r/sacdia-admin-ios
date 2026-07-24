import Foundation
import Observation

enum EvidenceReviewDecision: Sendable, Equatable {
    case approve(comments: String?)
    case reject(reason: String)
}

@MainActor
@Observable
final class ReviewDetailStore {
    private let repository: any EvidenceReviewRepository
    private weak var queueStore: ReviewQueueStore?
    private var loadTask: Task<Void, Never>?
    private var confirmedDecisionRequiresFinalization = false

    let reviewID: EvidenceReviewID
    var authorization: AuthorizationContext
    var networkAvailability: NetworkAvailability
    var detailState: LoadState<EvidenceReviewDetail> = .idle
    var historyState: LoadState<[EvidenceReviewHistoryEntry]> = .idle
    var mutationState: MutationState = .idle
    var proposedDecision: EvidenceReviewDecision?
    var hasPresentedEvidence = false

    init(
        reviewID: EvidenceReviewID,
        repository: any EvidenceReviewRepository,
        authorization: AuthorizationContext,
        networkAvailability: NetworkAvailability,
        queueStore: ReviewQueueStore? = nil
    ) {
        self.reviewID = reviewID
        self.repository = repository
        self.authorization = authorization
        self.networkAvailability = networkAvailability
        self.queueStore = queueStore
    }

    var detail: EvidenceReviewDetail? {
        switch detailState {
        case let .loaded(value), let .loading(previous: .some(value)), let .failed(_, previous: .some(value)):
            value
        default:
            nil
        }
    }

    var history: [EvidenceReviewHistoryEntry] {
        switch historyState {
        case let .loaded(value), let .loading(previous: .some(value)), let .failed(_, previous: .some(value)):
            value
        default:
            []
        }
    }

    var canMakeDecision: Bool {
        authorization.canReviewEvidence
            && networkAvailability == .online
            && detail != nil
            && hasPresentedEvidence
            && mutationState != .saving
    }

    func synchronize(authorization: AuthorizationContext, networkAvailability: NetworkAvailability) {
        self.authorization = authorization
        self.networkAvailability = networkAvailability

        guard authorization.canReviewEvidence else {
            cancelLoading()
            clearAfterPermissionRevocation()
            return
        }
    }

    func startLoading() {
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.load()
        }
    }

    func cancelLoading() {
        loadTask?.cancel()
        loadTask = nil
        restoreLoadingState()
    }

    func load() async {
        guard authorization.canReviewEvidence else {
            clearAfterPermissionRevocation()
            return
        }
        guard networkAvailability == .online else {
            detailState = .failed(EvidenceReviewStoreError.offline, previous: detail)
            historyState = .failed(EvidenceReviewStoreError.offline, previous: history.isEmpty ? nil : history)
            return
        }

        let previousDetail = detail
        let previousHistory = history.isEmpty ? nil : history
        detailState = .loading(previous: previousDetail)
        historyState = .loading(previous: previousHistory)

        let repository = self.repository
        let reviewID = self.reviewID
        async let detailResult = EvidenceReviewConcurrentLoaders.detail(repository, reviewID)
        async let historyResult = EvidenceReviewConcurrentLoaders.history(repository, reviewID)
        let (loadedDetail, loadedHistory) = await (detailResult, historyResult)

        guard !Task.isCancelled else {
            restoreLoadingState()
            return
        }

        apply(loadedDetail, previous: previousDetail, to: &detailState)
        apply(loadedHistory, previous: previousHistory, to: &historyState)
    }

    func markEvidencePresented() {
        guard detail != nil else { return }
        hasPresentedEvidence = true
    }

    func requestApproval(comments: String?) -> Bool {
        if let prerequisiteError = decisionPrerequisiteError() {
            mutationState = .failed(prerequisiteError)
            return false
        }

        let normalizedComments = comments?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let commentsToSend = normalizedComments?.isEmpty == true ? nil : normalizedComments

        mutationState = .validating
        guard let commentsToSend, commentsToSend.count <= 500 else {
            if commentsToSend == nil {
                proposedDecision = .approve(comments: nil)
                mutationState = .idle
                return true
            }
            mutationState = .failed(EvidenceReviewStoreError.approvalCommentsTooLong)
            return false
        }

        proposedDecision = .approve(comments: commentsToSend)
        mutationState = .idle
        return true
    }

    func requestRejection(reason: String) -> Bool {
        if let prerequisiteError = decisionPrerequisiteError() {
            mutationState = .failed(prerequisiteError)
            return false
        }

        let normalizedReason = reason.trimmingCharacters(in: .whitespacesAndNewlines)
        mutationState = .validating
        guard (1 ... 1000).contains(normalizedReason.count) else {
            mutationState = .failed(EvidenceReviewStoreError.invalidRejectionReason)
            return false
        }

        proposedDecision = .reject(reason: normalizedReason)
        mutationState = .idle
        return true
    }

    func cancelDecision() {
        proposedDecision = nil
        mutationState = .idle
    }

    /// This is the only method that invokes an irreversible server transition.
    func confirmDecision() async -> Bool {
        guard let proposedDecision else { return false }
        guard authorization.canReviewEvidence else {
            mutationState = .failed(EvidenceReviewStoreError.permission)
            return false
        }
        guard networkAvailability == .online else {
            mutationState = .failed(EvidenceReviewStoreError.offline)
            return false
        }
        guard detail != nil, hasPresentedEvidence else {
            mutationState = .failed(EvidenceReviewStoreError.evidenceMustBePresented)
            return false
        }

        mutationState = .saving
        do {
            switch proposedDecision {
            case let .approve(comments):
                try await repository.approve(id: reviewID, comments: comments)
            case let .reject(reason):
                try await repository.reject(id: reviewID, reason: reason)
            }

            mutationState = .succeeded
            self.proposedDecision = nil
            confirmedDecisionRequiresFinalization = true
            return true
        } catch is CancellationError {
            mutationState = .idle
            return false
        } catch {
            mutationState = .failed(EvidenceReviewStoreError.map(error))
            return false
        }
    }

    /// Keeps the confirmation result visible until its sheet closes, then reconciles the queue.
    func finalizeConfirmedDecision() async {
        guard confirmedDecisionRequiresFinalization else { return }
        confirmedDecisionRequiresFinalization = false
        await queueStore?.removeReviewedItem(reviewID)
        detailState = .idle
        historyState = .idle
        mutationState = .idle
        hasPresentedEvidence = false
    }

    private func clearAfterPermissionRevocation() {
        detailState = .failed(EvidenceReviewStoreError.permission, previous: nil)
        historyState = .failed(EvidenceReviewStoreError.permission, previous: nil)
        mutationState = .idle
        proposedDecision = nil
        confirmedDecisionRequiresFinalization = false
        hasPresentedEvidence = false
    }

    private func decisionPrerequisiteError() -> APIError? {
        guard authorization.canReviewEvidence else {
            return EvidenceReviewStoreError.permission
        }
        guard networkAvailability == .online else {
            return EvidenceReviewStoreError.offline
        }
        guard detail != nil, hasPresentedEvidence else {
            return EvidenceReviewStoreError.evidenceMustBePresented
        }
        return nil
    }

    private func restoreLoadingState() {
        if case let .loading(previous: .some(previous)) = detailState {
            detailState = .loaded(previous)
        } else if case .loading = detailState {
            detailState = .idle
        }

        if case let .loading(previous: .some(previous)) = historyState {
            historyState = .loaded(previous)
        } else if case .loading = historyState {
            historyState = .idle
        }
    }

    private func apply<Value: Sendable>(
        _ result: Result<Value, Error>,
        previous: Value?,
        to state: inout LoadState<Value>
    ) {
        switch result {
        case let .success(value):
            state = .loaded(value)
        case .failure(_ as CancellationError):
            state = previous.map(LoadState.loaded) ?? .idle
        case let .failure(error):
            state = .failed(EvidenceReviewStoreError.map(error), previous: previous)
        }
    }
}

enum EvidenceReviewStoreError {
    static let evidenceMustBePresented = APIError.invalidRequest(
        message: String(localized: "Revisa la evidencia antes de tomar una decisión.")
    )
    static let invalidPage = APIError.invalidRequest(
        message: String(localized: "La página solicitada no es válida.")
    )
    static let invalidRejectionReason = APIError.invalidRequest(
        message: String(localized: "El motivo de rechazo debe tener entre 1 y 1000 caracteres.")
    )
    static let approvalCommentsTooLong = APIError.invalidRequest(
        message: String(localized: "El comentario de aprobación no puede superar 500 caracteres.")
    )
    static let offline = APIError(
        kind: .network,
        statusCode: nil,
        code: nil,
        message: String(localized: "Esta operación requiere conexión a internet."),
        fieldViolations: []
    )
    static let permission = APIError(
        kind: .permission,
        statusCode: 403,
        code: nil,
        message: String(localized: "No tienes permiso para revisar evidencias."),
        fieldViolations: []
    )

    static func map(_ error: Error) -> APIError {
        if let error = error as? APIError { return error }
        if error is EvidenceReviewBoundaryError {
            return APIError(
                kind: .authentication,
                statusCode: nil,
                code: nil,
                message: String(localized: "La autenticación administrativa aún no está disponible para esta app."),
                fieldViolations: []
            )
        }
        return APIError.invalidResponse(message: String(localized: "No fue posible completar la revisión."))
    }
}

private enum EvidenceReviewConcurrentLoaders {
    static let detail: @Sendable (any EvidenceReviewRepository, EvidenceReviewID) async -> Result<EvidenceReviewDetail, Error> = { repository, reviewID in
        do {
            return .success(try await repository.detail(id: reviewID))
        } catch {
            return .failure(error)
        }
    }

    static let history: @Sendable (any EvidenceReviewRepository, EvidenceReviewID) async -> Result<[EvidenceReviewHistoryEntry], Error> = { repository, reviewID in
        do {
            return .success(try await repository.history(id: reviewID))
        } catch {
            return .failure(error)
        }
    }
}
