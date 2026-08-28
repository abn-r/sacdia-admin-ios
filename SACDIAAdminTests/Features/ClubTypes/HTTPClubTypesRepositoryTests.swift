import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Club Types contract", .serialized)
struct HTTPClubTypesRepositoryTests {
    @Test func sendsPublishedPathsAuthorizationAndBodies() async throws {
        let requests = ClubTypeLockedRequests()
        URLProtocolStub.register(host: "club-types.contract.test") { request in
            requests.append(request)
            let data: Data
            if request.httpMethod == "GET" {
                data = Self.listData
            } else {
                data = Self.itemData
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
            URLProtocolStub.unregister(host: "club-types.contract.test")
        }

        let repository = HTTPClubTypesRepository(
            client: APIClient(
                baseURL: URL(string: "https://club-types.contract.test/api/v1")!,
                session: Self.stubbedSession
            ),
            tokenProvider: ClubTypeFixedToken()
        )
        let draft = ClubTypeDraft(name: "Conquistadores")

        _ = try await repository.listClubTypes()
        _ = try await repository.createClubType(draft)
        _ = try await repository.updateClubType(id: 7, draft: draft)
        _ = try await repository.deactivateClubType(id: 7)

        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(
            captured.map { $0.url?.path }
                == [
                    "/api/v1/admin/club-types",
                    "/api/v1/admin/club-types",
                    "/api/v1/admin/club-types/7",
                    "/api/v1/admin/club-types/7"
                ]
        )
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token"
        })

        let bodyData = try #require(captured[1].httpBody)
        let body = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
        #expect(body?["name"] as? String == "Conquistadores")
        #expect(body?["active"] as? Bool == true)
    }

    private static let listData = Data("""
    {"status":"success","data":[{"club_type_id":7,"name":"Conquistadores","active":true}]}
    """.utf8)

    private static let itemData = Data("""
    {"status":"success","data":{"club_type_id":7,"name":"Conquistadores","active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct ClubTypeFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class ClubTypeLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
