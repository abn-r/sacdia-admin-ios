import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Allergies contract", .serialized)
struct HTTPAllergiesRepositoryTests {
    @Test func sendsPublishedIntPathsAuthorizationAndPartialUpdateBody() async throws {
        let requests = AllergyLockedRequests()
        URLProtocolStub.register(host: "allergies.contract.test") { request in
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
        defer { URLProtocolStub.unregister(host: "allergies.contract.test") }

        let repository = HTTPAllergiesRepository(
            client: APIClient(
                baseURL: URL(string: "https://allergies.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: AllergyFixedToken()
        )
        var original = AllergyDraft(
            name: "Polen",
            description: "Descripción de prueba",
            isActive: true
        )
        original.translations[1].name = "Pollen"
        original.translations[2].name = "Pollen français"
        var updated = original
        updated.description = ""
        updated.translations[1].name = ""

        _ = try await repository.listAllergies()
        _ = try await repository.createAllergy(original)
        _ = try await repository.updateAllergy(
            id: 7,
            draft: updated,
            original: original
        )
        _ = try await repository.deactivateAllergy(
            id: 7
        )

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/allergies",
            "/api/v1/admin/allergies",
            "/api/v1/admin/allergies/7",
            "/api/v1/admin/allergies/7"
        ])
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let createData = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createData) as? [String: Any]
        #expect(create?["name"] as? String == "Polen")
        #expect(create?["description"] as? String == "Descripción de prueba")
        let createTranslations = create?["translations"] as? [[String: Any]]
        #expect(createTranslations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "Pollen")
        #expect(createTranslations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Pollen français")

        let updateData = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updateData) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["name"] == nil)
        #expect(update?["active"] == nil)
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
        #expect(translations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Pollen français")
    }


    @Test func sendsPreciseTranslationsForSingleLocaleEditAndFullClear() async throws {
        let requests = AllergyLockedRequests()
        URLProtocolStub.register(host: "allergies.translations.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "allergies.translations.test") }

        let repository = HTTPAllergiesRepository(
            client: APIClient(
                baseURL: URL(string: "https://allergies.translations.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: AllergyFixedToken()
        )
        let empty = AllergyDraft(name: "Polen")
        var onlyEnglish = empty
        onlyEnglish.translations[1].name = "Pollen"

        var allLocales = AllergyDraft(name: "Polen")
        allLocales.translations[1].name = "Pollen"
        allLocales.translations[2].name = "Pollen français"
        var cleared = allLocales
        cleared.translations[1].name = ""
        cleared.translations[2].name = ""

        _ = try await repository.updateAllergy(
            id: 7,
            draft: onlyEnglish,
            original: empty
        )
        _ = try await repository.updateAllergy(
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
        #expect(singleTranslations?.first?["name"] as? String == "Pollen")

        let fullClear = try #require(captured[1].httpBody)
        let clearPayload = try JSONSerialization.jsonObject(with: fullClear) as? [String: Any]
        #expect(clearPayload?["translations"] as? [[String: Any]] == [])
    }

    private static let listData = Data("""
    {"status":"success","data":[{"allergy_id":7,"name":"Polen","description":"Descripción de prueba","active":true,"translations":[]}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"allergy_id":7,"name":"Polen","description":"Descripción de prueba","active":true,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct AllergyFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class AllergyLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
