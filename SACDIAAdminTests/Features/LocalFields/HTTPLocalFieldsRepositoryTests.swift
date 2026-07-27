import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Local Fields contract", .serialized)
struct HTTPLocalFieldsRepositoryTests {
    @Test func sendsPublishedPathsQueryAuthorizationAndBodies() async throws {
        let requests = LocalFieldLockedRequests()
        URLProtocolStub.register(host: "local-fields.contract.test") { request in
            requests.append(request)
            let path = request.url?.path ?? ""
            let data: Data
            if path.hasSuffix("/unions") {
                data = Data(
                    "{\"status\":\"success\",\"data\":[{\"union_id\":7,\"name\":\"Unión Mexicana\",\"abbreviation\":\"UMN\",\"active\":true}]}".utf8
                )
            } else if request.httpMethod == "GET" {
                data = Self.localFieldListData
            } else {
                data = Self.localFieldData
            }
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: nil
            )!
            return .success((response, data))
        }
        defer {
            URLProtocolStub.unregister(host: "local-fields.contract.test")
        }

        let repository = HTTPLocalFieldsRepository(
            client: APIClient(
                baseURL: URL(
                    string: "https://local-fields.contract.test/api/v1"
                )!,
                session: Self.stubbedSession
            ),
            tokenProvider: LocalFieldFixedToken()
        )
        let draft = LocalFieldDraft(
            name: "Campo Norte",
            abbreviation: "CN",
            unionID: 7
        )

        _ = try await repository.listLocalFields(
            filters: LocalFieldListFilters(unionID: 7)
        )
        _ = try await repository.listUnionOptions()
        _ = try await repository.createLocalField(draft)
        _ = try await repository.updateLocalField(id: 12, draft: draft)
        _ = try await repository.deactivateLocalField(id: 12)

        let captured = requests.values
        #expect(
            captured.map(\.httpMethod)
                == ["GET", "GET", "POST", "PATCH", "DELETE"]
        )
        #expect(captured[0].url?.query == "unionId=7")
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization")
                == "Bearer safe-token"
        })

        let bodyData = try #require(captured[2].httpBody)
        let body = try JSONSerialization.jsonObject(
            with: bodyData
        ) as? [String: Any]
        #expect(body?["union_id"] as? Int == 7)
        #expect(body?["active"] as? Bool == true)
    }

    private static let localFieldListData = Data("""
    {"status":"success","data":[{"local_field_id":12,"name":"Campo Norte","abbreviation":"CN","union_id":7,"active":true}]}
    """.utf8)

    private static let localFieldData = Data("""
    {"status":"success","data":{"local_field_id":12,"name":"Campo Norte","abbreviation":"CN","union_id":7,"active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct LocalFieldFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class LocalFieldLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
