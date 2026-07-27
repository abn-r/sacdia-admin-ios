import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Districts contract", .serialized)
struct HTTPDistrictsRepositoryTests {
    @Test func sendsPublishedPathsQueryAuthorizationAndBodies() async throws {
        let requests = DistrictLockedRequests()
        URLProtocolStub.register(host: "districts.contract.test") { request in
            requests.append(request)
            let path = request.url?.path ?? ""
            let data: Data
            if path.hasSuffix("/local-fields") {
                data = Data(
                    "{\"status\":\"success\",\"data\":[{\"local_field_id\":12,\"name\":\"Campo Norte\",\"active\":true}]}".utf8
                )
            } else if request.httpMethod == "GET" {
                data = Self.districtListData
            } else {
                data = Self.districtData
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
            URLProtocolStub.unregister(host: "districts.contract.test")
        }

        let repository = HTTPDistrictsRepository(
            client: APIClient(
                baseURL: URL(
                    string: "https://districts.contract.test/api/v1"
                )!,
                session: Self.stubbedSession
            ),
            tokenProvider: DistrictFixedToken()
        )
        let draft = DistrictDraft(
            name: "Distrito Norte",
            localFieldID: 12
        )

        _ = try await repository.listDistricts(
            filters: DistrictListFilters(localFieldID: 12)
        )
        _ = try await repository.listLocalFieldOptions()
        _ = try await repository.createDistrict(draft)
        _ = try await repository.updateDistrict(id: 21, draft: draft)
        _ = try await repository.deactivateDistrict(id: 21)

        let captured = requests.values
        #expect(
            captured.map(\.httpMethod)
                == ["GET", "GET", "POST", "PATCH", "DELETE"]
        )
        #expect(captured[0].url?.query == "localFieldId=12")
        #expect(captured.allSatisfy {
            $0.value(forHTTPHeaderField: "Authorization")
                == "Bearer safe-token"
        })

        let bodyData = try #require(captured[2].httpBody)
        let body = try JSONSerialization.jsonObject(
            with: bodyData
        ) as? [String: Any]
        #expect(body?["local_field_id"] as? Int == 12)
        #expect(body?["active"] as? Bool == true)
    }

    private static let districtListData = Data("""
    {"status":"success","data":[{"districlub_type_id":21,"name":"Distrito Norte","local_field_id":12,"active":true}]}
    """.utf8)

    private static let districtData = Data("""
    {"status":"success","data":{"districlub_type_id":21,"name":"Distrito Norte","local_field_id":12,"active":true}}
    """.utf8)

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }
}

private struct DistrictFixedToken: AdminAccessTokenProviding {
    func accessToken() async -> String? { "safe-token" }
}

private final class DistrictLockedRequests: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [URLRequest] = []

    var values: [URLRequest] {
        lock.withLock { storage }
    }

    func append(_ request: URLRequest) {
        lock.withLock { storage.append(request) }
    }
}
