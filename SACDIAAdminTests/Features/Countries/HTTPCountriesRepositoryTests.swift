import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("HTTP Countries contract", .serialized)
struct HTTPCountriesRepositoryTests {
    @Test func sendsPublishedMethodsPathsAuthorizationAndBodiesWithoutQueries() async throws {
        let requests = LockedRequests()
        URLProtocolStub.register(host: "countries.contract.test") { request in
            requests.append(request)
            let data = request.httpMethod == "GET"
                ? Data("{\"status\":\"success\",\"data\":[{\"country_id\":1,\"name\":\"México\",\"abbreviation\":\"MX\",\"active\":true}]}".utf8)
                : Data("{\"status\":\"success\",\"data\":{\"country_id\":1,\"name\":\"México\",\"abbreviation\":\"MX\",\"active\":true}}".utf8)
            return .success((HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, data))
        }
        defer { URLProtocolStub.unregister(host: "countries.contract.test") }
        let repository = HTTPCountriesRepository(client: APIClient(baseURL: URL(string: "https://countries.contract.test/api/v1")!, session: Self.stubbedSession), tokenProvider: FixedToken())
        _ = try await repository.listCountries()
        _ = try await repository.createCountry(CountryDraft(name: "México", abbreviation: "MX"))
        _ = try await repository.updateCountry(id: 1, draft: CountryDraft(name: "México", abbreviation: "MX"))
        _ = try await repository.deactivateCountry(id: 1)
        let captured = requests.values
        #expect(captured.map(\.httpMethod) == ["GET", "POST", "PATCH", "DELETE"])
        #expect(captured.map { $0.url?.path } == ["/api/v1/admin/countries", "/api/v1/admin/countries", "/api/v1/admin/countries/1", "/api/v1/admin/countries/1"])
        #expect(captured.allSatisfy { $0.value(forHTTPHeaderField: "Authorization") == "Bearer safe-token" && $0.url?.query == nil })
        let bodyData = try #require(captured[1].httpBody)
        let body = try JSONSerialization.jsonObject(with: bodyData) as? [String: Any]
        #expect(body?["name"] as? String == "México")
        #expect(body?["abbreviation"] as? String == "MX")
        #expect(body?["active"] as? Bool == true)
    }

    private static var stubbedSession: URLSession { let config = URLSessionConfiguration.ephemeral; config.protocolClasses = [URLProtocolStub.self]; return URLSession(configuration: config) }
}

private struct FixedToken: AdminAccessTokenProviding { func accessToken() async -> String? { "safe-token" } }
private final class LockedRequests: @unchecked Sendable { private let lock = NSLock(); private var storage: [URLRequest] = []; var values: [URLRequest] { lock.withLock { storage } }; func append(_ request: URLRequest) { lock.withLock { storage.append(request) } } }
