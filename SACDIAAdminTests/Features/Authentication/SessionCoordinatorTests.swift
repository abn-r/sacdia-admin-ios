import Foundation
import Testing
@testable import SACDIAAdmin

struct SessionCoordinatorTests {
    @Test
    func serializesConcurrentRefreshesAndPersistsOnlyTheRefreshCredential() async throws {
        let store = InMemorySessionCredentialStore(initialCredential: RefreshCredential(rawValue: "refresh-1"))
        let refresher = CountingSessionRefresher()
        let coordinator = SessionCoordinator(credentialStore: store)

        async let first = coordinator.refresh(using: refresher)
        async let second = coordinator.refresh(using: refresher)
        let tokens = try await [first, second]

        #expect(tokens == ["access-2", "access-2"])
        let callCount = await refresher.callCount
        let savedCredential = await store.savedCredential
        #expect(callCount == 1)
        #expect(savedCredential == RefreshCredential(rawValue: "refresh-2"))
    }

    @Test
    func keychainStoreDeletesPersistedRefreshCredential() async throws {
        let store = KeychainSessionStore(
            service: "com.sacdia.admin.tests.\(UUID().uuidString)",
            account: "session"
        )

        try await store.save(RefreshCredential(rawValue: "refresh-secret"))
        try await store.save(RefreshCredential(rawValue: "rotated-refresh-secret"))
        #expect(try await store.load() == RefreshCredential(rawValue: "rotated-refresh-secret"))

        try await store.delete()
        #expect(try await store.load() == nil)
    }
}

private actor InMemorySessionCredentialStore: SessionCredentialStore {
    private var credential: RefreshCredential?

    init(initialCredential: RefreshCredential?) {
        credential = initialCredential
    }

    var savedCredential: RefreshCredential? {
        credential
    }

    func load() async throws -> RefreshCredential? {
        credential
    }

    func save(_ credential: RefreshCredential) async throws {
        self.credential = credential
    }

    func delete() async throws {
        credential = nil
    }
}

private actor CountingSessionRefresher: SessionRefreshing {
    private(set) var callCount = 0

    func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal {
        callCount += 1
        try await Task.sleep(for: .milliseconds(10))
        return SessionRenewal(accessToken: "access-2", refreshCredential: RefreshCredential(rawValue: "refresh-2"))
    }
}
