import Foundation

struct SessionRenewal: Sendable, Equatable {
    let accessToken: String
    let refreshCredential: RefreshCredential?
}

protocol SessionRefreshing: Sendable {
    func refresh(using refreshCredential: RefreshCredential) async throws -> SessionRenewal
}

enum SessionCoordinatorError: Error, Equatable, Sendable {
    case missingRefreshCredential
}

actor SessionCoordinator {
    private let credentialStore: any SessionCredentialStore
    private var accessToken: String?
    private var inFlightRefresh: Task<SessionRenewal, Error>?

    init(credentialStore: any SessionCredentialStore) {
        self.credentialStore = credentialStore
    }

    func currentAccessToken() -> String? {
        accessToken
    }

    func setAccessToken(_ token: String?) {
        accessToken = token
    }

    func establish(accessToken: String, refreshCredential: RefreshCredential?) async throws {
        guard !accessToken.isEmpty else {
            throw APIError.invalidResponse(message: String(localized: "El servidor no devolvió una sesión válida."))
        }

        if let refreshCredential {
            try await credentialStore.save(refreshCredential)
        } else {
            try await credentialStore.delete()
        }
        self.accessToken = accessToken
    }

    func storedRefreshCredential() async throws -> RefreshCredential? {
        try await credentialStore.load()
    }

    func refresh(rejectedAccessToken: String?, using refresher: any SessionRefreshing) async throws -> String {
        if let accessToken, accessToken != rejectedAccessToken {
            return accessToken
        }
        if let inFlightRefresh {
            return try await inFlightRefresh.value.accessToken
        }

        let task = Task { [credentialStore, refresher] () throws -> SessionRenewal in
            guard let credential = try await credentialStore.load() else {
                throw SessionCoordinatorError.missingRefreshCredential
            }
            let renewal = try await refresher.refresh(using: credential)
            if let refreshCredential = renewal.refreshCredential {
                try await credentialStore.save(refreshCredential)
            }
            return renewal
        }
        inFlightRefresh = task

        do {
            let renewal = try await task.value
            accessToken = renewal.accessToken
            inFlightRefresh = nil
            return renewal.accessToken
        } catch {
            inFlightRefresh = nil
            throw error
        }
    }

    func refresh(using refresher: any SessionRefreshing) async throws -> String {
        try await refresh(rejectedAccessToken: nil, using: refresher)
    }

    func clearSession() async throws {
        accessToken = nil
        inFlightRefresh?.cancel()
        inFlightRefresh = nil
        try await credentialStore.delete()
    }
}
