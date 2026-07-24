import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Authorized retry boundary", .serialized)
struct AuthorizedAPIClientTests {
    @Test func retriesExactlyOnceAfterUnauthorizedRefresh() async throws {
        let attempts = Counter()
        URLProtocolStub.register(host: "authorized.retry.test") { request in
            let count = attempts.increment()
            let status = count == 1 ? 401 : 200
            #expect(request.value(forHTTPHeaderField: "Authorization") == (count == 1 ? "Bearer old" : "Bearer refreshed"))
            return .success((HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data("{\"status\":\"success\",\"data\":{\"country_id\":1,\"name\":\"México\",\"abbreviation\":\"MX\",\"active\":true}}".utf8)))
        }
        defer { URLProtocolStub.unregister(host: "authorized.retry.test") }
        let coordinator = SessionCoordinator(credentialStore: MemoryCredentials())
        await coordinator.setAccessToken("old")
        let client = AuthorizedAPIClient(client: APIClient(baseURL: URL(string: "https://authorized.retry.test/api/v1")!, session: Self.stubbedSession), session: coordinator, refresher: Refresher())
        let _: APIEnvelope<CountryDTO> = try await client.execute(CountriesEndpoint.deactivate(id: 1), as: APIEnvelope<CountryDTO>.self)
        #expect(attempts.value == 2)
    }

    @Test func doesNotRetryCancellation() async {
        URLProtocolStub.register(host: "authorized.cancel.test") { _ in .failure(URLError(.cancelled)) }
        defer { URLProtocolStub.unregister(host: "authorized.cancel.test") }
        let coordinator = SessionCoordinator(credentialStore: MemoryCredentials())
        await coordinator.setAccessToken("old")
        let client = AuthorizedAPIClient(client: APIClient(baseURL: URL(string: "https://authorized.cancel.test/api/v1")!, session: Self.stubbedSession), session: coordinator, refresher: Refresher())
        await #expect(throws: CancellationError.self) { try await client.executeVoid(CountriesEndpoint.deactivate(id: 1)) }
    }

    @Test func concurrentOldTokenUnauthorizedResponsesRefreshOnlyOnce() async throws {
        let barrier = OldTokenBarrier()
        URLProtocolStub.register(host: "authorized.concurrent.test") { request in
            if request.value(forHTTPHeaderField: "Authorization") == "Bearer old" {
                Task { await barrier.recordOldTokenRequest() }
                return .success((HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!, Data()))
            }
            return .success((HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data("{\"status\":\"success\",\"data\":{\"country_id\":1,\"name\":\"México\",\"abbreviation\":\"MX\",\"active\":true}}".utf8)))
        }
        defer { URLProtocolStub.unregister(host: "authorized.concurrent.test") }
        let refresher = GatedRefresher(barrier: barrier)
        let coordinator = SessionCoordinator(credentialStore: MemoryCredentials())
        await coordinator.setAccessToken("old")
        let client = AuthorizedAPIClient(client: APIClient(baseURL: URL(string: "https://authorized.concurrent.test/api/v1")!, session: Self.stubbedSession), session: coordinator, refresher: refresher)
        async let first: APIEnvelope<CountryDTO> = client.execute(CountriesEndpoint.deactivate(id: 1), as: APIEnvelope<CountryDTO>.self)
        async let second: APIEnvelope<CountryDTO> = client.execute(CountriesEndpoint.deactivate(id: 2), as: APIEnvelope<CountryDTO>.self)
        _ = try await (first, second)
        #expect(await refresher.refreshCalls == 1)
    }

    @Test func concurrentMissingTokenRequestsRefreshOnlyOnceBeforeSending() async throws {
        URLProtocolStub.register(host: "authorized.missing.test") { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer refreshed")
            return .success((HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data("{\"status\":\"success\",\"data\":{\"country_id\":1,\"name\":\"México\",\"abbreviation\":\"MX\",\"active\":true}}".utf8)))
        }
        defer { URLProtocolStub.unregister(host: "authorized.missing.test") }
        let refresher = CountingRefresher()
        let coordinator = SessionCoordinator(credentialStore: MemoryCredentials())
        let client = AuthorizedAPIClient(client: APIClient(baseURL: URL(string: "https://authorized.missing.test/api/v1")!, session: Self.stubbedSession), session: coordinator, refresher: refresher)
        async let first: APIEnvelope<CountryDTO> = client.execute(CountriesEndpoint.deactivate(id: 1), as: APIEnvelope<CountryDTO>.self)
        async let second: APIEnvelope<CountryDTO> = client.execute(CountriesEndpoint.deactivate(id: 2), as: APIEnvelope<CountryDTO>.self)
        _ = try await (first, second)
        #expect(await refresher.refreshCalls == 1)
    }

    @Test func requestsLocalExpirationWhenRefreshRequiresMfaAgain() async {
        URLProtocolStub.register(host: "authorized.mfa-expired.test") { request in
            .success((
                HTTPURLResponse(
                    url: request.url!,
                    statusCode: 401,
                    httpVersion: nil,
                    headerFields: nil
                )!,
                Data()
            ))
        }
        defer { URLProtocolStub.unregister(host: "authorized.mfa-expired.test") }

        let coordinator = SessionCoordinator(credentialStore: MemoryCredentials())
        await coordinator.setAccessToken("old")
        let expiration = ExpirationRecorder()
        let client = AuthorizedAPIClient(
            client: APIClient(
                baseURL: URL(string: "https://authorized.mfa-expired.test/api/v1")!,
                session: Self.stubbedSession
            ),
            session: coordinator,
            refresher: MFARequiredRefresher(),
            onAuthenticationExpired: {
                await expiration.record()
            }
        )

        await #expect(throws: AdminAuthenticationBoundaryError.mfaReauthenticationRequired) {
            let _: APIEnvelope<CountryDTO> = try await client.execute(
                CountriesEndpoint.deactivate(id: 1),
                as: APIEnvelope<CountryDTO>.self
            )
        }
        #expect(await expiration.count == 1)
    }

    private static var stubbedSession: URLSession { let config = URLSessionConfiguration.ephemeral; config.protocolClasses = [URLProtocolStub.self]; return URLSession(configuration: config) }
}

private actor MemoryCredentials: SessionCredentialStore { func load() async throws -> RefreshCredential? { RefreshCredential(rawValue: "refresh") }; func save(_ credential: RefreshCredential) async throws {}; func delete() async throws {} }
private struct Refresher: SessionRefreshing { func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal { SessionRenewal(accessToken: "refreshed", refreshCredential: nil) } }
private final class Counter: @unchecked Sendable { private let lock = NSLock(); private var count = 0; var value: Int { lock.withLock { count } }; func increment() -> Int { lock.withLock { count += 1; return count } } }
private actor OldTokenBarrier { private var arrivals = 0; private var waiters: [CheckedContinuation<Void, Never>] = []; func recordOldTokenRequest() { arrivals += 1; if arrivals == 2 { let continuations = waiters; waiters.removeAll(); continuations.forEach { $0.resume() } } }; func waitForBoth() async { guard arrivals < 2 else { return }; await withCheckedContinuation { waiters.append($0) } } }
private actor GatedRefresher: SessionRefreshing { let barrier: OldTokenBarrier; private(set) var refreshCalls = 0; init(barrier: OldTokenBarrier) { self.barrier = barrier }; func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal { refreshCalls += 1; await barrier.waitForBoth(); return SessionRenewal(accessToken: "refreshed", refreshCredential: nil) } }
private actor CountingRefresher: SessionRefreshing { private(set) var refreshCalls = 0; func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal { refreshCalls += 1; return SessionRenewal(accessToken: "refreshed", refreshCredential: nil) } }
private struct MFARequiredRefresher: SessionRefreshing { func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal { throw AdminAuthenticationBoundaryError.mfaReauthenticationRequired } }
private actor ExpirationRecorder { private(set) var count = 0; func record() { count += 1 } }
