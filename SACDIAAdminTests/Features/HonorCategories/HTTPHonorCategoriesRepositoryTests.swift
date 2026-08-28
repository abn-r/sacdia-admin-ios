import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP HonorCategories contract", .serialized)
struct HTTPHonorCategoriesRepositoryTests {
    @Test func sendsPublishedPaginationSearchDetailPathsAndPayloads() async throws {
        let requests = HonorCategoryLockedRequests()
        URLProtocolStub.register(host: "honor-categories.contract.test") { request in
            requests.append(request)
            let isList = request.url?.path == "/api/v1/admin/honor-categories"
            let data = isList ? Self.listData : Self.itemData
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "honor-categories.contract.test") }

        let repository = HTTPHonorCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://honor-categories.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: HonorCategoryFixedToken()
        )
        let original = HonorCategoryDraft(
            name: "Naturaleza",
            description: "Aire libre",
            icon: 5,
            isActive: true
        )
        var updated = original
        updated.description = ""
        updated.icon = nil
        updated.isActive = false

        _ = try await repository.listHonorCategories(page: 2, limit: 20, search: "Aire libre")
        _ = try await repository.honorCategory(id: 7)
        _ = try await repository.createHonorCategory(original)
        _ = try await repository.updateHonorCategory(id: 7, draft: updated, original: original)
        _ = try await repository.deactivateHonorCategory(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == [
            "/api/v1/admin/honor-categories",
            "/api/v1/admin/honor-categories/7",
            "/api/v1/admin/honor-categories",
            "/api/v1/admin/honor-categories/7",
            "/api/v1/admin/honor-categories/7"
        ])
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token" })
        let listQuery = URLComponents(url: try #require(captured[0].url), resolvingAgainstBaseURL: false)?.queryItems
        #expect(listQuery?.first(where: { $0.name == "page" })?.value == "2")
        #expect(listQuery?.first(where: { $0.name == "limit" })?.value == "20")
        #expect(listQuery?.first(where: { $0.name == "search" })?.value == "Aire libre")

        let create = try JSONSerialization.jsonObject(with: try #require(captured[2].httpBody)) as? [String: Any]
        #expect(create?["name"] as? String == "Naturaleza")
        #expect(create?["icon"] as? Int == 5)
        #expect(create?["active"] as? Bool == true)

        let update = try JSONSerialization.jsonObject(with: try #require(captured[3].httpBody)) as? [String: Any]
        #expect(update?["description"] as? String == "")
        #expect(update?["icon"] is NSNull)
        #expect(update?["active"] as? Bool == false)
        #expect(update?["name"] == nil)
    }

    @Test func clampsListQueryAtTheBoundaryAndOmitsUnchangedIcon() throws {
        let endpoint = HonorCategoriesEndpoint.list(
            page: 0,
            limit: 1_000,
            search: String(repeating: "a", count: 101)
        )
        let request = try endpoint.makeRequest(
            baseURL: URL(string: "https://honor-categories.contract.test/api/v1")!
        )
        let query = try #require(URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems)
        #expect(query.first(where: { $0.name == "page" })?.value == "1")
        #expect(query.first(where: { $0.name == "limit" })?.value == "100")
        #expect(query.first(where: { $0.name == "search" })?.value?.count == 100)
    }

    @Test func omitsIconWhenItDidNotChange() async throws {
        let requests = HonorCategoryLockedRequests()
        URLProtocolStub.register(host: "honor-categories.icon.test") { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return .success((response, Self.itemData))
        }
        defer { URLProtocolStub.unregister(host: "honor-categories.icon.test") }

        let repository = HTTPHonorCategoriesRepository(
            client: APIClient(
                baseURL: URL(string: "https://honor-categories.icon.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: HonorCategoryFixedToken()
        )
        let original = HonorCategoryDraft(name: "Naturaleza", description: "Aire libre", icon: 5)
        var changed = original
        changed.description = "Actualizada"

        _ = try await repository.updateHonorCategory(id: 7, draft: changed, original: original)

        let payload = try JSONSerialization.jsonObject(
            with: try #require(requests.values.first?.httpBody)
        ) as? [String: Any]
        #expect(payload?["icon"] == nil)
        #expect(payload?["description"] as? String == "Actualizada")
    }

    private static let listData = Data("""
    {"status":"success","data":{"items":[{"honor_category_id":7,"name":"Naturaleza","description":"Aire libre","icon":5,"active":true,"_count":{"honors":12}}],"total":31,"page":2,"limit":20}}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"honor_category_id":7,"name":"Naturaleza","description":"Aire libre","icon":5,"active":true,"_count":{"honors":12}}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct HonorCategoryFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class HonorCategoryLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] { lock.withLock { storage } }
    func append(_ request: URLRequest) { lock.withLock { storage.append(request) } }
}
