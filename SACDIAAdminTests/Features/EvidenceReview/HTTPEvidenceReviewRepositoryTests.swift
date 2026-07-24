import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Evidence review HTTP contract", .serialized)
struct HTTPEvidenceReviewRepositoryTests {
    @Test func sendsExactSingleReviewRequestsAndMapsAllCanonicalPayloads() async throws {
        let requests = LockedRequests()
        URLProtocolStub.register(host: "evidence-review.contract.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, responseData(for: request)))
        }
        defer { URLProtocolStub.unregister(host: "evidence-review.contract.test") }

        let repository = await makeRepository(host: "evidence-review.contract.test")
        let classID = EvidenceReviewID(type: .class, value: 17)
        let honorID = EvidenceReviewID(type: .honor, value: 42)

        let pending = try await repository.pending(page: 2, limit: 20, type: .class)
        let classDetail = try await repository.detail(id: classID)
        let honorDetail = try await repository.detail(id: honorID)
        let history = try await repository.history(id: honorID)
        try await repository.approve(id: classID, comments: "Evidencia legible.")
        try await repository.approve(id: honorID, comments: nil)
        try await repository.reject(id: honorID, reason: "Falta evidencia del requisito 2.")

        #expect(pending.items[0].id == classID)
        #expect(pending.items[0].memberIsDeleted)
        #expect(pending.items[0].submittedAt == fractionalDate("2026-07-23T15:04:05.678Z"))
        #expect(classDetail.files[0].uploadedAt == nonFractionalDate("2026-07-20T10:30:00Z"))
        #expect(honorDetail.honorReviewPacket?.id == 42)
        #expect(honorDetail.honorReviewPacket?.requirements[0].evidences[0].id == -100001)
        #expect(honorDetail.honorReviewPacket?.requirements[0].completedAt == nonFractionalDate("2026-07-19T08:00:00Z"))
        #expect(history.map(\.createdAt) == [
            nonFractionalDate("2026-07-18T08:00:00Z"),
            fractionalDate("2026-07-21T11:12:13.456Z")
        ])
        #expect(Set(history.map(\.id)).count == history.count)
        #expect(EvidenceReviewCachePolicy.policy == .noStore)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "GET", "GET", "GET", "POST", "POST", "POST"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/evidence-review/pending",
            "/api/v1/evidence-review/class/17",
            "/api/v1/evidence-review/honor/42",
            "/api/v1/evidence-review/honor/42/history",
            "/api/v1/evidence-review/class/17/approve",
            "/api/v1/evidence-review/honor/42/approve",
            "/api/v1/evidence-review/honor/42/reject"
        ])
        #expect(captured[0].url?.query == "limit=20&page=2&type=class")
        #expect(captured.dropFirst().allSatisfy { $0.url?.query == nil })
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer review-token" })
        let classApprovalBody = try #require(captured[4].httpBody)
        let honorApprovalBody = try #require(captured[5].httpBody)
        let rejectionBody = try #require(captured[6].httpBody)
        #expect(String(data: classApprovalBody, encoding: .utf8) == "{\"comments\":\"Evidencia legible.\"}")
        #expect(String(data: honorApprovalBody, encoding: .utf8) == "{}")
        #expect(String(data: rejectionBody, encoding: .utf8) == "{\"reason\":\"Falta evidencia del requisito 2.\"}")
    }

    @Test func rejectsPagesBeforeOneWithoutMakingARequest() async {
        let repository = await makeRepository(host: "evidence-review.invalid-pagination.test")

        await #expect(throws: APIError.self) {
            try await repository.pending(page: 0, limit: 20, type: nil)
        }
    }

    private func makeRepository(host: String) async -> HTTPEvidenceReviewRepository {
        let credentials = ReviewCredentials()
        let session = SessionCoordinator(credentialStore: credentials)
        await session.setAccessToken("review-token")

        let client = APIClient(
            baseURL: URL(string: "https://\(host)/api/v1")!,
            session: stubbedSession
        )
        return HTTPEvidenceReviewRepository(
            client: AuthorizedAPIClient(client: client, session: session, refresher: ReviewRefresher())
        )
    }

    private var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private func responseData(for request: URLRequest) -> Data {
    switch request.url?.path {
    case "/api/v1/evidence-review/pending":
        Data("""
        {"status":"success","data":{"data":[{"id":17,"type":"class","status":"SUBMITTED","member_name":"Ana Pérez","member_is_deleted":true,"member_id":"member-17","entity_name":"Amigo","section_name":"Naturaleza","entity_description":null,"module_name":"Módulo 1","file_count":1,"submitted_at":"2026-07-23T15:04:05.678Z","validated_at":null,"rejection_reason":null}],"total":1,"page":2,"limit":20}}
        """.utf8)
    case "/api/v1/evidence-review/class/17":
        Data("""
        {"status":"success","data":{"id":17,"type":"class","status":"SUBMITTED","member_name":"Ana Pérez","member_is_deleted":false,"member_id":"member-17","entity_name":"Amigo","section_name":"Naturaleza","entity_description":null,"module_name":"Módulo 1","file_count":1,"submitted_at":"2026-07-23T15:04:05.678Z","validated_at":null,"rejection_reason":null,"files":[{"evidence_file_id":99,"file_url":"https://files.example/class.pdf","file_name":"class.pdf","file_type":"application/pdf","uploaded_at":"2026-07-20T10:30:00Z"}],"validated_by_name":null}}
        """.utf8)
    case "/api/v1/evidence-review/honor/42":
        Data("""
        {"status":"success","data":{"id":42,"type":"honor","status":"PENDING_REVIEW","member_name":"Luis Gómez","member_is_deleted":false,"member_id":"member-42","entity_name":"Campamento","section_name":"Campamento","entity_description":"Especialidad","module_name":null,"file_count":2,"submitted_at":"2026-07-22T11:12:13Z","validated_at":null,"rejection_reason":null,"files":[{"evidence_file_id":10,"file_url":"https://files.example/honor.pdf","file_name":"honor.pdf","file_type":"application/pdf","uploaded_at":"2026-07-22T11:12:13.456Z"}],"validated_by_name":"Coordinadora","honor_review_packet":{"user_honor_id":42,"honor_id":7,"honor_name":"Campamento","validation_status":"PENDING_REVIEW","completion_mode":"MANUAL","progress":{"total_requirements":2,"completed_count":1,"progress_percentage":50.0},"completed_format_file":null,"general_files":[],"requirement_files":[{"evidence_file_id":-100001,"file_url":"https://files.example/requirement.jpg","file_name":"requirement.jpg","file_type":"image/jpeg","uploaded_at":"2026-07-20T10:30:00.123Z"}],"requirements":[{"requirement_id":71,"requirement_number":"2.1","display_label":"Armar una carpa","requirement_text":"Demostrar armado.","requires_evidence":true,"completed":true,"text_response":"Hecho","completed_at":"2026-07-19T08:00:00Z","evidence_count":1,"evidences":[{"evidence_file_id":-100001,"file_url":"https://files.example/requirement.jpg","file_name":"requirement.jpg","file_type":"image/jpeg","uploaded_at":"2026-07-20T10:30:00.123Z"}]}]}}}
        """.utf8)
    case "/api/v1/evidence-review/honor/42/history":
        Data("""
        {"status":"success","data":[{"action":"submitted","performed_by_name":"Luis Gómez","comment":null,"created_at":"2026-07-18T08:00:00Z"},{"action":"reviewed","performed_by_name":"Coordinadora","comment":"Correcto","created_at":"2026-07-21T11:12:13.456Z"}]}
        """.utf8)
    default:
        Data("{\"status\":\"success\",\"data\":{}}".utf8)
    }
}

private actor ReviewCredentials: SessionCredentialStore {
    func load() async throws -> RefreshCredential? {
        RefreshCredential(rawValue: "refresh")
    }

    func save(_ credential: RefreshCredential) async throws {}
    func delete() async throws {}
}

private struct ReviewRefresher: SessionRefreshing {
    func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal {
        SessionRenewal(accessToken: "refreshed", refreshCredential: nil)
    }
}

private final class LockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage = [URLRequest]()

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}

private func fractionalDate(_ value: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return formatter.date(from: value)
}

private func nonFractionalDate(_ value: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.date(from: value)
}
