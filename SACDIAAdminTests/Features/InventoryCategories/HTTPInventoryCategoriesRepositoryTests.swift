import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP InventoryCategories contract", .serialized)
struct HTTPInventoryCategoriesRepositoryTests {
    @Test func sendsPublishedPathsAuthorizationAndNameOnlyTranslationPayload() async throws {
        let requests = InventoryCategoryLockedRequests()
        URLProtocolStub.register(host: "inventory-categories.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET" ? Self.listData : Self.itemData
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "inventory-categories.contract.test") }

        let repository = HTTPInventoryCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://inventory-categories.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: InventoryCategoryFixedToken()
        )
        var original = InventoryCategoryDraft(name: "Equipamiento", icon: 5, isActive: false)
        original.translations[1].name = "Equipment"
        original.translations[2].name = "Équipement"
        var updated = original
        updated.icon = nil
        updated.translations[1].name = ""

        _ = try await repository.listInventoryCategories()
        _ = try await repository.createInventoryCategory(original)
        _ = try await repository.updateInventoryCategory(id: 7, draft: updated, original: original)
        _ = try await repository.deactivateInventoryCategory(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/inventory-categories",
            "/api/v1/admin/inventory-categories",
            "/api/v1/admin/inventory-categories/7",
            "/api/v1/admin/inventory-categories/7"
        ])
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token" })

        let create = try JSONSerialization.jsonObject(with: try #require(captured[1].httpBody)) as? [String: Any]
        #expect(create?["name"] as? String == "Equipamiento")
        #expect(create?["icon"] as? Int == 5)
        #expect(create?["active"] as? Bool == false)
        let createTranslations = create?["translations"] as? [[String: Any]]
        #expect(createTranslations?.allSatisfy { $0["description"] == nil } == true)

        let update = try JSONSerialization.jsonObject(with: try #require(captured[2].httpBody)) as? [String: Any]
        #expect(update?["icon"] as? Int == 0)
        #expect(update?["name"] == nil)
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
        #expect(translations?.first { $0["locale"] as? String == "fr" }?["name"] as? String == "Équipement")
    }

    @Test func sendsSingleLocaleEditAndFullTranslationClearWithoutNullRows() async throws {
        let requests = InventoryCategoryLockedRequests()
        URLProtocolStub.register(host: "inventory-categories.translations.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "inventory-categories.translations.test") }

        let repository = HTTPInventoryCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://inventory-categories.translations.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: InventoryCategoryFixedToken()
        )
        let empty = InventoryCategoryDraft(name: "Equipamiento")
        var onlyEnglish = empty
        onlyEnglish.translations[1].name = "Equipment"

        var allLocales = empty
        allLocales.translations[1].name = "Equipment"
        allLocales.translations[2].name = "Équipement"
        var cleared = allLocales
        cleared.translations[1].name = ""
        cleared.translations[2].name = ""

        _ = try await repository.updateInventoryCategory(id: 7, draft: onlyEnglish, original: empty)
        _ = try await repository.updateInventoryCategory(id: 7, draft: cleared, original: allLocales)

        let captured = requests.values
        let singlePayload = try JSONSerialization.jsonObject(with: try #require(captured[0].httpBody)) as? [String: Any]
        let singleTranslations = singlePayload?["translations"] as? [[String: Any]]
        #expect(singleTranslations?.count == 1)
        #expect(singleTranslations?.first?["locale"] as? String == "en")

        let clearPayload = try JSONSerialization.jsonObject(with: try #require(captured[1].httpBody)) as? [String: Any]
        #expect(clearPayload?["translations"] as? [[String: Any]] == [])
    }

    private static let listData = Data("""
    {"status":"success","data":[{"inventory_category_id":7,"name":"Equipamiento","icon":5,"active":false,"translations":[]}]}
    """.utf8)
    private static let itemData = Data("""
    {"status":"success","data":{"inventory_category_id":7,"name":"Equipamiento","icon":5,"active":false,"translations":[]}}
    """.utf8)
    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct InventoryCategoryFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class InventoryCategoryLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []
    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
