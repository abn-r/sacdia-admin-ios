import Foundation
import SwiftUI

enum EvidenceReviewPreviewFixtures {
    static let authorization = AuthorizationContext(permissions: [], globalRoles: ["coordinator"])

    @MainActor
    static func container() -> AppContainer {
        let session = AppSession()
        session.establishAuthorizedSession(authorization)
        return AppContainer(session: session, reviewRepository: Repository())
    }

    @MainActor
    static func queueStore(
        state: LoadState<EvidenceReviewPage>,
        networkAvailability: NetworkAvailability = .online
    ) -> ReviewQueueStore {
        let store = ReviewQueueStore(
            repository: Repository(),
            authorization: authorization,
            networkAvailability: networkAvailability
        )
        store.state = state
        if case let .loaded(page) = state {
            store.page = page.page
            store.total = page.total
            store.limit = page.limit
            store.selectedReviewID = page.items.first?.id
        }
        return store
    }

    @MainActor
    static func detailStore(
        detail: EvidenceReviewDetail,
        mutationState: MutationState = .idle
    ) -> ReviewDetailStore {
        let store = ReviewDetailStore(
            reviewID: detail.id,
            repository: Repository(),
            authorization: authorization,
            networkAvailability: .online
        )
        store.detailState = .loaded(detail)
        store.historyState = .loaded(history)
        store.hasPresentedEvidence = true
        store.mutationState = mutationState
        return store
    }

    static var page: EvidenceReviewPage {
        EvidenceReviewPage(items: [classDetail.item, honorDetail.item], total: 2, page: 1, limit: 20)
    }

    static var classDetail: EvidenceReviewDetail {
        detail(from: """
        {
          "id": 101, "type": "class", "status": "PENDING_REVIEW",
          "member_name": "María López", "member_is_deleted": false, "member_id": "member-101",
          "entity_name": "Clase de Amigo", "section_name": "Avance", "entity_description": "Trabajo práctico de la clase.",
          "module_name": "Amigo", "file_count": 1, "submitted_at": "2026-07-20T10:30:00Z",
          "validated_at": null, "rejection_reason": null, "validated_by_name": null,
          "files": [{"evidence_file_id": 1001, "file_url": "https://evidence.example.test/class.pdf", "file_name": "clase-amigo.pdf", "file_type": "application/pdf", "uploaded_at": "2026-07-20T10:30:00Z"}]
        }
        """)
    }

    static var honorDetail: EvidenceReviewDetail {
        detail(from: """
        {
          "id": 202, "type": "honor", "status": "SUBMITTED",
          "member_name": "Cuenta eliminada", "member_is_deleted": true, "member_id": "member-202",
          "entity_name": "Honor de Campamento", "section_name": "Honores", "entity_description": "Evidencia de requisitos.",
          "module_name": "Especialidades", "file_count": 3, "submitted_at": "2026-07-21T11:00:00Z",
          "validated_at": null, "rejection_reason": null, "validated_by_name": null, "files": [],
          "honor_review_packet": {
            "user_honor_id": 202, "honor_id": 9, "honor_name": "Campamento", "validation_status": "PENDING_REVIEW", "completion_mode": "EVIDENCE",
            "progress": {"total_requirements": 2, "completed_count": 2, "progress_percentage": 100},
            "completed_format_file": {"evidence_file_id": 2001, "file_url": "https://evidence.example.test/format.pdf", "file_name": "formato.pdf", "file_type": "application/pdf", "uploaded_at": "2026-07-21T11:00:00Z"},
            "general_files": [{"evidence_file_id": 2002, "file_url": "https://evidence.example.test/general.jpg", "file_name": "campamento.jpg", "file_type": "image/jpeg", "uploaded_at": "2026-07-21T11:00:00Z"}],
            "requirement_files": [],
            "requirements": [{"requirement_id": 1, "requirement_number": "1", "display_label": "Primer requisito", "requirement_text": "Armar una carpa.", "requires_evidence": true, "completed": true, "text_response": "Realizado en el club.", "completed_at": "2026-07-21T11:00:00Z", "evidence_count": 1, "evidences": [{"evidence_file_id": 2003, "file_url": "https://evidence.example.test/requirement.jpg", "file_name": "carpa.jpg", "file_type": "image/jpeg", "uploaded_at": "2026-07-21T11:00:00Z"}]}]
          }
        }
        """)
    }

    static var history: [EvidenceReviewHistoryEntry] {
        [
            EvidenceReviewHistoryEntry(
                dto: historyDTO(from: "{\"action\":\"submitted\",\"performed_by_name\":\"María López\",\"comment\":\"Evidencia enviada\",\"created_at\":\"2026-07-20T10:30:00Z\"}"),
                reviewID: classDetail.id
            )
        ]
    }

    private static func detail(from source: String) -> EvidenceReviewDetail {
        do {
            return try EvidenceReviewDetail(dto: makeDecoder().decode(EvidenceReviewDetailDTO.self, from: Data(source.utf8)))
        } catch {
            preconditionFailure("Invalid evidence review preview fixture: \(error)")
        }
    }

    private static func historyDTO(from source: String) -> EvidenceReviewHistoryEntryDTO {
        do {
            return try makeDecoder().decode(EvidenceReviewHistoryEntryDTO.self, from: Data(source.utf8))
        } catch {
            preconditionFailure("Invalid evidence review history preview fixture: \(error)")
        }
    }

    private static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    actor Repository: EvidenceReviewRepository {
        func pending(page: Int, limit: Int, type: EvidenceType?) async throws -> EvidenceReviewPage {
            let items = EvidenceReviewPreviewFixtures.page.items.filter { type == nil || $0.id.type == type }
            return EvidenceReviewPage(items: items, total: items.count, page: page, limit: limit)
        }

        func detail(id: EvidenceReviewID) async throws -> EvidenceReviewDetail {
            id.type == .class ? EvidenceReviewPreviewFixtures.classDetail : EvidenceReviewPreviewFixtures.honorDetail
        }

        func approve(id: EvidenceReviewID, comments: String?) async throws {}
        func reject(id: EvidenceReviewID, reason: String) async throws {}
        func history(id: EvidenceReviewID) async throws -> [EvidenceReviewHistoryEntry] { EvidenceReviewPreviewFixtures.history }
    }
}

#Preview("Cola cargada") {
    ReviewQueueView(
        container: EvidenceReviewPreviewFixtures.container(),
        queueStore: EvidenceReviewPreviewFixtures.queueStore(state: .loaded(EvidenceReviewPreviewFixtures.page))
    )
}

#Preview("Cola vacía") {
    ReviewQueueView(
        container: EvidenceReviewPreviewFixtures.container(),
        queueStore: EvidenceReviewPreviewFixtures.queueStore(state: .empty)
    )
}

#Preview("Cola con error") {
    ReviewQueueView(
        container: EvidenceReviewPreviewFixtures.container(),
        queueStore: EvidenceReviewPreviewFixtures.queueStore(
            state: .failed(APIError.invalidResponse(message: "Error de ejemplo"), previous: nil)
        )
    )
}

#Preview("Cola sin conexión") {
    ReviewQueueView(
        container: EvidenceReviewPreviewFixtures.container(),
        queueStore: EvidenceReviewPreviewFixtures.queueStore(
            state: .failed(EvidenceReviewStoreError.offline, previous: EvidenceReviewPreviewFixtures.page),
            networkAvailability: .offline
        )
    )
}

#Preview("Detalle de clase") {
    NavigationStack {
        ReviewDetailView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.classDetail), onClose: {})
    }
}

#Preview("Detalle de honor") {
    NavigationStack {
        ReviewDetailView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.honorDetail), onClose: {})
    }
}

#Preview("Decisión de aprobación") {
    ReviewDecisionView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.classDetail), kind: .approve)
}

#Preview("Decisión de rechazo") {
    ReviewDecisionView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.classDetail), kind: .reject)
}

#Preview("Decisión guardando") {
    ReviewDecisionView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.classDetail, mutationState: .saving), kind: .approve)
}

#Preview("Decisión con error") {
    ReviewDecisionView(
        store: EvidenceReviewPreviewFixtures.detailStore(
            detail: EvidenceReviewPreviewFixtures.classDetail,
            mutationState: .failed(APIError.invalidResponse(message: "Error de ejemplo"))
        ),
        kind: .reject
    )
}

#Preview("Detalle con tipo dinámico grande", traits: .sizeThatFitsLayout) {
    ReviewDetailView(store: EvidenceReviewPreviewFixtures.detailStore(detail: EvidenceReviewPreviewFixtures.honorDetail), onClose: {})
        .environment(\.dynamicTypeSize, .accessibility3)
        .transaction { $0.animation = nil }
}
