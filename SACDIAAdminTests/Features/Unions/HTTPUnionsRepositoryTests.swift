import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Unions contract", .serialized)
struct HTTPUnionsRepositoryTests {
    @Test func sendsPublishedPathsQueriesAuthorizationAndBodies() async throws {
        let requests = UnionLockedRequests()
        URLProtocolStub.register(host: "unions.contract.test") { request in
            requests.append(request)
            let path = request.url?.path ?? ""
            let data: Data
            if path.hasSuffix("/countries") {
                data = Data(
                    "{\"status\":\"success\",\"data\":[{\"country_id\":1,\"name\":\"México\",\"active\":true}]}".utf8
                )
            } else if path.hasSuffix("/divisions") {
                data = Data(
                    "{\"status\":\"success\",\"data\":[{\"division_id\":2,\"name\":\"División Interamericana\",\"abbreviation\":\"DIA\",\"active\":true}]}".utf8
                )
            } else if request.httpMethod == "GET" {
                data = Self.unionListData
            } else {
                data = Self.unionData
            }
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, data))
        }
        defer { URLProtocolStub.unregister(host: "unions.contract.test") }

        let repository = HTTPUnionsRepository(
            client: APIClient(
                baseURL: URL(string: "https://unions.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: UnionFixedToken()
        )
        let filters = UnionListFilters(countryID: 1, divisionID: 2)
        let draft = UnionDraft(
            name: "Unión Mexicana",
            abbreviation: "UMN",
            countryID: 1,
            divisionID: 2
        )

        _ = try await repository.listUnions(filters: filters)
        _ = try await repository.listCountryOptions()
        _ = try await repository.listDivisionOptions()
        _ = try await repository.createUnion(draft)
        _ = try await repository.updateUnion(id: 7, draft: draft)
        _ = try await repository.deactivateUnion(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "GET", "GET", "POST", "PATCH", "DELETE"])
        #expect(captured[0].url?.query == "countryId=1&divisionId=2")
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let bodyData = try #require(captured[3].httpBody)
        let body = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
        #expect(body?["country_id"] as? Int == 1)
        #expect(body?["division_id"] as? Int == 2)
        #expect(body?["active"] as? Bool == true)
    }

    private static let unionListData = Data("""
    {"status":"success","data":[{"union_id":7,"name":"Unión Mexicana","abbreviation":"UMN","country_id":1,"division_id":2,"active":true}]}
    """.utf8)

    private static let unionData = Data("""
    {"status":"success","data":{"union_id":7,"name":"Unión Mexicana","abbreviation":"UMN","country_id":1,"division_id":2,"active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct UnionFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class UnionLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
