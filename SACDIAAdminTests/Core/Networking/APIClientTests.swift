import Foundation
import Testing
@testable import SACDIAAdmin

@Suite(.serialized)
struct APIClientTests {
    @Test
    func decodesTypedSuccessEnvelope() async throws {
        URLProtocolStub.register(host: "api.client.test") { request in
            #expect(request.url?.absoluteString == "https://api.client.test/api/v1/countries")
            return .success(Self.response(statusCode: 200, body: Self.successEnvelope))
        }
        defer { URLProtocolStub.unregister(host: "api.client.test") }

        let client = APIClient(baseURL: URL(string: "https://api.client.test/api/v1")!, session: Self.stubbedSession)
        let endpoint = APIEndpoint(method: .get, path: "countries")
        let envelope: APIEnvelope<CountryPayload> = try await client.execute(endpoint, as: APIEnvelope<CountryPayload>.self)

        #expect(envelope.status == "success")
        #expect(envelope.data == CountryPayload(id: "country-1", name: "Argentina"))
    }

    @Test
    func retriesOnlyOneTransientReadRequest() async throws {
        let attempts = LockedCounter()
        URLProtocolStub.register(host: "api.retry.test") { request in
            let attempt = attempts.increment()
            if attempt == 1 {
                return .failure(URLError(.networkConnectionLost))
            }

            return .success(Self.response(statusCode: 200, body: Self.successEnvelope))
        }
        defer { URLProtocolStub.unregister(host: "api.retry.test") }

        let client = APIClient(baseURL: URL(string: "https://api.retry.test/api/v1")!, session: Self.stubbedSession)
        let endpoint = APIEndpoint(method: .get, path: "countries", retryPolicy: .transientReadOnce)
        let _: APIEnvelope<CountryPayload> = try await client.execute(endpoint, as: APIEnvelope<CountryPayload>.self)

        #expect(attempts.value == 2)
    }

    @Test
    func doesNotRetryCancelledRequest() async {
        URLProtocolStub.register(host: "api.cancel.test") { _ in .failure(URLError(.cancelled)) }
        defer { URLProtocolStub.unregister(host: "api.cancel.test") }

        let client = APIClient(baseURL: URL(string: "https://api.cancel.test/api/v1")!, session: Self.stubbedSession)
        let endpoint = APIEndpoint(method: .get, path: "countries", retryPolicy: .transientReadOnce)

        await #expect(throws: CancellationError.self) {
            let _: APIEnvelope<CountryPayload> = try await client.execute(endpoint, as: APIEnvelope<CountryPayload>.self)
        }
    }

    @Test
    func decodesCanonicalPaginationWithoutANestedPageEnvelope() throws {
        let data = try fixture(named: "page")
        let envelope = try JSONDecoder().decode(APIEnvelope<[CountryPayload]>.self, from: data)
        let page = try Page(envelope: envelope)

        #expect(page.items == [CountryPayload(id: "country-1", name: "Argentina")])
        #expect(page.metadata == PageMetadata(
            page: 1,
            limit: 20,
            total: 1,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false
        ))
    }

    private static var stubbedSession: URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    private static var successEnvelope: Data {
        Data("""
        {"status":"success","data":{"id":"country-1","name":"Argentina"}}
        """.utf8)
    }

    private static func response(statusCode: Int, body: Data) -> (HTTPURLResponse, Data) {
        (
            HTTPURLResponse(
                url: URL(string: "https://api.example.test/api/v1/countries")!,
                statusCode: statusCode,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!,
            body
        )
    }

    private func fixture(named name: String) throws -> Data {
        final class BundleMarker {}
        let bundle = Bundle(for: BundleMarker.self)
        let url = try #require(bundle.url(forResource: name, withExtension: "json"))
        return try Data(contentsOf: url)
    }
}

private struct CountryPayload: Codable, Equatable, Sendable {
    let id: String
    let name: String
}

private final class LockedCounter: @unchecked Sendable {
    private let lock = NSLock()
    private var storage = 0

    var value: Int {
        lock.withLock { storage }
    }

    func increment() -> Int {
        lock.withLock {
            storage += 1
            return storage
        }
    }
}
