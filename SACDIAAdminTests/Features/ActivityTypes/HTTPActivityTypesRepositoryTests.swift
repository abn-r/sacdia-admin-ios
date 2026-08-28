import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP ActivityTypes contract", .serialized)
struct HTTPActivityTypesRepositoryTests {
    @Test func sendsPublishedIntPathsAuthorizationAndPartialUpdateBody() async throws {
        let requests = ActivityTypeLockedRequests()
        URLProtocolStub.register(host: "activity-types.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET" ? Self.listData : Self.itemData
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "activity-types.contract.test") }

        let repository = HTTPActivityTypesRepository(
            client: APIClient(
                baseURL: URL(string: "https://activity-types.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: ActivityTypeFixedToken()
        )
        var original = ActivityTypeDraft(
            code: "culto",
            name: "Ibuprofeno",
            description: "Antiinflamatorio",
            isActive: true
        )
        original.translations[1].name = "Ibuprofen"
        original.translations[2].name = "Ibuprofène français"
        var updated = original
        updated.description = ""
        updated.translations[1].name = ""

        _ = try await repository.listActivityTypes()
        _ = try await repository.createActivityType(original)
        _ = try await repository.updateActivityType(
            id: 7,
            draft: updated,
            original: original
        )
        _ = try await repository.deactivateActivityType(
            id: 7
        )

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/activity-types",
            "/api/v1/admin/activity-types",
            "/api/v1/admin/activity-types/7",
            "/api/v1/admin/activity-types/7"
        ])
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let createData = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createData) as? [String: Any]
        #expect(create?["code"] as? String == "CULTO")
        #expect(create?["name"] as? String == "Ibuprofeno")
        #expect(create?["description"] as? String == "Antiinflamatorio")
        let createTranslations = create?["translations"] as? [[String: Any]]
        #expect(createTranslations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "Ibuprofen")
        #expect(createTranslations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Ibuprofène français")

        let updateData = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updateData) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["name"] == nil)
        #expect(update?["active"] == nil)
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
        #expect(translations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Ibuprofène français")
    }


    @Test func sendsPreciseTranslationsForSingleLocaleEditAndFullClear() async throws {
        let requests = ActivityTypeLockedRequests()
        URLProtocolStub.register(host: "activity-types.translations.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "activity-types.translations.test") }

        let repository = HTTPActivityTypesRepository(
            client: APIClient(
                baseURL: URL(string: "https://activity-types.translations.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: ActivityTypeFixedToken()
        )
        let empty = ActivityTypeDraft(code: "CULTO", name: "Ibuprofeno")
        var onlyEnglish = empty
        onlyEnglish.translations[1].name = "Ibuprofen"

        var allLocales = ActivityTypeDraft(code: "CULTO", name: "Ibuprofeno")
        allLocales.translations[1].name = "Ibuprofen"
        allLocales.translations[2].name = "Ibuprofène français"
        var cleared = allLocales
        cleared.translations[1].name = ""
        cleared.translations[2].name = ""

        _ = try await repository.updateActivityType(
            id: 7,
            draft: onlyEnglish,
            original: empty
        )
        _ = try await repository.updateActivityType(
            id: 7,
            draft: cleared,
            original: allLocales
        )

        let captured = requests.values
        #expect(captured.count == 2)
        let singleEdit = try #require(captured[0].httpBody)
        let singlePayload = try JSONSerialization.jsonObject(with: singleEdit) as? [String: Any]
        let singleTranslations = singlePayload?["translations"] as? [[String: Any]]
        #expect(singleTranslations?.count == 1)
        #expect(singleTranslations?.first?["locale"] as? String == "en")
        #expect(singleTranslations?.first?["name"] as? String == "Ibuprofen")

        let fullClear = try #require(captured[1].httpBody)
        let clearPayload = try JSONSerialization.jsonObject(with: fullClear) as? [String: Any]
        #expect(clearPayload?["translations"] as? [[String: Any]] == [])
    }

    private static let listData = Data("""
    {"status":"success","data":[{"activity_type_id":7,"code":"CULTO","name":"Ibuprofeno","description":"Antiinflamatorio","active":true,"translations":[]}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"activity_type_id":7,"code":"CULTO","name":"Ibuprofeno","description":"Antiinflamatorio","active":true,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct ActivityTypeFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class ActivityTypeLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
