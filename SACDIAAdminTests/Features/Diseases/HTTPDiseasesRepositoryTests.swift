import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Diseases contract", .serialized)
struct HTTPDiseasesRepositoryTests {
    @Test func sendsPublishedIntPathsAuthorizationAndPartialUpdateBody() async throws {
        let requests = DiseaseLockedRequests()
        URLProtocolStub.register(host: "diseases.contract.test") { request in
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
        defer { URLProtocolStub.unregister(host: "diseases.contract.test") }

        let repository = HTTPDiseasesRepository(
            client: APIClient(
                baseURL: URL(string: "https://diseases.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: DiseaseFixedToken()
        )
        var original = DiseaseDraft(
            name: "Asma",
            description: "Enfermedad respiratoria",
            isActive: true
        )
        original.translations[1].name = "Asthma"
        original.translations[2].name = "Asthme français"
        var updated = original
        updated.description = ""
        updated.translations[1].name = ""

        _ = try await repository.listDiseases()
        _ = try await repository.createDisease(original)
        _ = try await repository.updateDisease(
            id: 7,
            draft: updated,
            original: original
        )
        _ = try await repository.deactivateDisease(
            id: 7
        )

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/diseases",
            "/api/v1/admin/diseases",
            "/api/v1/admin/diseases/7",
            "/api/v1/admin/diseases/7"
        ])
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let createData = try #require(captured[1].httpBody)
        let create = try JSONSerialization.jsonObject(with: createData) as? [String: Any]
        #expect(create?["name"] as? String == "Asma")
        #expect(create?["description"] as? String == "Enfermedad respiratoria")
        let createTranslations = create?["translations"] as? [[String: Any]]
        #expect(createTranslations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "Asthma")
        #expect(createTranslations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Asthme français")

        let updateData = try #require(captured[2].httpBody)
        let update = try JSONSerialization.jsonObject(with: updateData) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["name"] == nil)
        #expect(update?["active"] == nil)
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
        #expect(translations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Asthme français")
    }


    @Test func sendsPreciseTranslationsForSingleLocaleEditAndFullClear() async throws {
        let requests = DiseaseLockedRequests()
        URLProtocolStub.register(host: "diseases.translations.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "diseases.translations.test") }

        let repository = HTTPDiseasesRepository(
            client: APIClient(
                baseURL: URL(string: "https://diseases.translations.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: DiseaseFixedToken()
        )
        let empty = DiseaseDraft(name: "Asma")
        var onlyEnglish = empty
        onlyEnglish.translations[1].name = "Asthma"

        var allLocales = DiseaseDraft(name: "Asma")
        allLocales.translations[1].name = "Asthma"
        allLocales.translations[2].name = "Asthme français"
        var cleared = allLocales
        cleared.translations[1].name = ""
        cleared.translations[2].name = ""

        _ = try await repository.updateDisease(
            id: 7,
            draft: onlyEnglish,
            original: empty
        )
        _ = try await repository.updateDisease(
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
        #expect(singleTranslations?.first?["name"] as? String == "Asthma")

        let fullClear = try #require(captured[1].httpBody)
        let clearPayload = try JSONSerialization.jsonObject(with: fullClear) as? [String: Any]
        #expect(clearPayload?["translations"] as? [[String: Any]] == [])
    }

    private static let listData = Data("""
    {"status":"success","data":[{"disease_id":7,"name":"Asma","description":"Enfermedad respiratoria","active":true,"translations":[]}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"disease_id":7,"name":"Asma","description":"Enfermedad respiratoria","active":true,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct DiseaseFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class DiseaseLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
