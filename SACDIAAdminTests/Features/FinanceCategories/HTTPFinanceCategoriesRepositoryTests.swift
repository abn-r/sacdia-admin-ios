import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP FinanceCategories contract", .serialized)
struct HTTPFinanceCategoriesRepositoryTests {
    @Test func sendsPublishedIntPathsAuthorizationAndTypeIconPayload() async throws {
        let requests = FinanceCategoryLockedRequests()
        URLProtocolStub.register(host: "finance-categories.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET" ? Self.listData : Self.itemData
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "finance-categories.contract.test") }

        let repository = HTTPFinanceCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://finance-categories.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: FinanceCategoryFixedToken()
        )
        var original = FinanceCategoryDraft(
            name: "Diezmos",
            description: "Ingresos",
            type: FinanceCategoryType.income.rawValue,
            icon: 5,
            isActive: false
        )
        original.translations[1].name = "Tithes"
        original.translations[2].description = "Revenus"
        var updated = original
        updated.type = FinanceCategoryType.expense.rawValue
        updated.icon = 8
        updated.description = ""
        updated.translations[1].name = ""

        _ = try await repository.listFinanceCategories()
        _ = try await repository.createFinanceCategory(original)
        _ = try await repository.updateFinanceCategory(id: 7, draft: updated, original: original)
        _ = try await repository.deactivateFinanceCategory(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/finance-categories",
            "/api/v1/admin/finance-categories",
            "/api/v1/admin/finance-categories/7",
            "/api/v1/admin/finance-categories/7"
        ])
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token" })

        let create = try JSONSerialization.jsonObject(with: try #require(captured[1].httpBody)) as? [String: Any]
        #expect(create?["name"] as? String == "Diezmos")
        #expect(create?["type"] as? Int == 1)
        #expect(create?["icon"] as? Int == 5)
        #expect(create?["active"] as? Bool == false)

        let update = try JSONSerialization.jsonObject(with: try #require(captured[2].httpBody)) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["type"] as? Int == 2)
        #expect(update?["icon"] as? Int == 8)
        #expect(update?["name"] == nil)
        let translations = update?["translations"] as? [[String: Any]]
        #expect(translations?.count == 2)
        #expect(translations?.first { $0["locale"] as? String == "en" }?["name"] as? String == "")
    }

    @Test func sendsPreciseTranslationsForSingleLocaleEditAndFullClear() async throws {
        let requests = FinanceCategoryLockedRequests()
        URLProtocolStub.register(host: "finance-categories.translations.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "finance-categories.translations.test") }

        let repository = HTTPFinanceCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://finance-categories.translations.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: FinanceCategoryFixedToken()
        )
        let empty = FinanceCategoryDraft(name: "Diezmos")
        var onlyEnglish = empty
        onlyEnglish.translations[1].name = "Tithes"

        var allLocales = FinanceCategoryDraft(name: "Diezmos")
        allLocales.translations[1].name = "Tithes"
        allLocales.translations[2].name = "Dîmes"
        var cleared = allLocales
        cleared.translations[1].name = ""
        cleared.translations[2].name = ""

        _ = try await repository.updateFinanceCategory(id: 7, draft: onlyEnglish, original: empty)
        _ = try await repository.updateFinanceCategory(id: 7, draft: cleared, original: allLocales)

        let captured = requests.values
        let single = try JSONSerialization.jsonObject(with: try #require(captured[0].httpBody)) as? [String: Any]
        let singleTranslations = single?["translations"] as? [[String: Any]]
        #expect(singleTranslations?.count == 1)
        #expect(singleTranslations?.first?["locale"] as? String == "en")

        let clearedPayload = try JSONSerialization.jsonObject(with: try #require(captured[1].httpBody)) as? [String: Any]
        #expect(clearedPayload?["translations"] as? [[String: Any]] == [])
    }

    @Test func sendsZeroWhenAnExistingIconIsCleared() async throws {
        let requests = FinanceCategoryLockedRequests()
        URLProtocolStub.register(host: "finance-categories.icon.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "finance-categories.icon.test") }

        let repository = HTTPFinanceCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://finance-categories.icon.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: FinanceCategoryFixedToken()
        )
        let original = FinanceCategoryDraft(name: "Diezmos", icon: 5)
        var cleared = original
        cleared.icon = nil

        _ = try await repository.updateFinanceCategory(id: 7, draft: cleared, original: original)

        let payload = try JSONSerialization.jsonObject(with: try #require(requests.values.first?.httpBody)) as? [String: Any]
        #expect(payload?["icon"] as? Int == 0)
    }

    private static let listData = Data("""
    {"status":"success","data":[{"finance_category_id":7,"name":"Diezmos","description":"Ingresos","type":1,"icon":5,"active":false,"translations":[]}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"finance_category_id":7,"name":"Diezmos","description":"Ingresos","type":1,"icon":5,"active":false,"translations":[]}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct FinanceCategoryFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class FinanceCategoryLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
