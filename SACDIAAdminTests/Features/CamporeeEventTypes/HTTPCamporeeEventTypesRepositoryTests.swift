import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Camporee Event Types contract", .serialized)
struct HTTPCamporeeEventTypesRepositoryTests {
    @Test func sendsIntPathsAuthorizationNormalizedPayloadAndTranslationCleanup() async throws {
        let requests = CamporeeEventTypeLockedRequests()
        URLProtocolStub.register(host: "camporee-event-types.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET" ? Self.listData : Self.itemData
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "camporee-event-types.contract.test") }

        let repository = HTTPCamporeeEventTypesRepository(
            client: APIClient(
                baseURL: URL(string: "https://camporee-event-types.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: CamporeeEventTypeFixedToken()
        )
        var original = CamporeeEventTypeDraft(
            code: "  SPIRITUAL ",
            name: "Espiritual",
            description: "Devocional",
            displayOrder: 3,
            isActive: true
        )
        original.translations[1].name = "Spiritual"
        original.translations[2].name = "Spirituel"
        var updated = original
        updated.code = "  LOGISTICS  "
        updated.description = ""
        updated.displayOrder = 4
        updated.translations[1].name = ""

        _ = try await repository.listCamporeeEventTypes()
        _ = try await repository.createCamporeeEventType(original)
        _ = try await repository.updateCamporeeEventType(id: 7, draft: updated, original: original)
        _ = try await repository.deactivateCamporeeEventType(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/camporee-event-types",
            "/api/v1/admin/camporee-event-types",
            "/api/v1/admin/camporee-event-types/7",
            "/api/v1/admin/camporee-event-types/7"
        ])
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token" })

        let createPayload = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createPayload) as? [String: Any]
        #expect(create?["code"] as? String == "spiritual")
        #expect(create?["display_order"] as? Int == 3)
        let createTranslations = create?["translations"] as? [[String: Any]]
        #expect(createTranslations?.count == 2)

        let updatePayload = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updatePayload) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["display_order"] as? Int == 4)
        #expect(update?["code"] as? String == "logistics")
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
    }

    @Test func omitsCodeWhenWhitespaceAndCaseNormalizeToTheOriginal() throws {
        let original = CamporeeEventTypeDraft(code: "spiritual", name: "Espiritual")
        var draft = original
        draft.code = "  SPIRITUAL  "

        let endpoint = try CamporeeEventTypesEndpoint.update(
            id: 7,
            draft: draft,
            original: original
        )
        let data = try #require(endpoint.body)
        let payload = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        #expect(payload?["code"] == nil)
    }

    @Test func clearsAllTranslationsWithAnEmptyArray() async throws {
        let requests = CamporeeEventTypeLockedRequests()
        URLProtocolStub.register(host: "camporee-event-types.clear.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "camporee-event-types.clear.test") }

        let repository = HTTPCamporeeEventTypesRepository(
            client: APIClient(baseURL: URL(string: "https://camporee-event-types.clear.test/api/v1")!, session: Self.stubbedSession),
            tokenProvider: CamporeeEventTypeFixedToken()
        )
        var populated = CamporeeEventTypeDraft(code: "spiritual", name: "Espiritual")
        populated.translations[1].name = "Spiritual"
        var cleared = populated
        cleared.translations[1].name = ""

        _ = try await repository.updateCamporeeEventType(id: 7, draft: cleared, original: populated)
        let body = try #require(requests.values.first?.httpBody)
        let payload = try JSONSerialization.jsonObject(with: body) as? [String: Any]
        #expect(payload?["translations"] as? [[String: Any]] == [])
    }

    private static let listData = Data("""
    {"status":"success","data":[{"event_type_id":7,"code":"spiritual","name":"Espiritual","description":"Devocional","display_order":3,"active":true,"translations":[]}]}
    """.utf8)
    private static let itemData = Data("""
    {"status":"success","data":{"event_type_id":7,"code":"spiritual","name":"Espiritual","description":"Devocional","display_order":3,"active":true,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct CamporeeEventTypeFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class CamporeeEventTypeLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
