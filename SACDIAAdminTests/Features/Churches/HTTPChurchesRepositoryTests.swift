import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Churches contract", .serialized)
struct HTTPChurchesRepositoryTests {
    @Test func sendsPublishedPathsQueryAuthorizationAndBodies() async throws {
        let requests = ChurchLockedRequests()
        URLProtocolStub.register(host: "churches.contract.test") { request in
            requests.append(request)
            let path = request.url?.path ?? ""
            let data: Data
            if path.hasSuffix("/districts") {
                data = Data(
                    "{\"status\":\"success\",\"data\":[{\"districlub_type_id\":21,\"name\":\"Distrito Norte\",\"active\":true}]}".utf8
                )
            } else if request.httpMethod == "GET" {
                data = Self.churchListData
            } else {
                data = Self.churchData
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
            URLProtocolStub.unregister(host: "churches.contract.test")
        }

        let repository = HTTPChurchesRepository(
            client: APIClient(
                baseURL: URL(
                    string: "https://churches.contract.test/api/v1"
                )!,
                session: Self.stubbedSession
            ),
            tokenProvider: ChurchFixedToken()
        )
        let draft = ChurchDraft(
            name: "Iglesia Central",
            districtID: 21
        )

        _ = try await repository.listChurches(
            filters: ChurchListFilters(districtID: 21)
        )
        _ = try await repository.listDistrictOptions()
        _ = try await repository.createChurch(draft)
        _ = try await repository.updateChurch(id: 31, draft: draft)
        _ = try await repository.deactivateChurch(id: 31)

        let captured = requests.values
        #expect(
            captured.map(\.httpMethod)
                == ["GET", "GET", "POST", "PATCH", "DELETE"]
        )
        #expect(
            captured.map { $0.url?.path }
                == [
                    "/api/v1/admin/churches",
                    "/api/v1/admin/districts",
                    "/api/v1/admin/churches",
                    "/api/v1/admin/churches/31",
                    "/api/v1/admin/churches/31"
                ]
        )
        #expect(captured[0].url?.query == "districtId=21")
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization")
                == "Bearer safe-token"
        })

        let bodyData = try #require(captured[2].httpBody)
        let body = try JSONSerialization.jsonObject(
            with: bodyData
        ) as? [String: Any]
        #expect(body?["district_id"] as? Int == 21)
        #expect(body?["active"] as? Bool == true)
    }

    private static let churchListData = Data("""
    {"status":"success","data":[{"church_id":31,"name":"Iglesia Central","districlub_type_id":21,"active":true}]}
    """.utf8)

    private static let churchData = Data("""
    {"status":"success","data":{"church_id":31,"name":"Iglesia Central","districlub_type_id":21,"active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct ChurchFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class ChurchLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
