import Foundation

/// Auth lifecycle boundary. It retries exactly once only after a server 401 and a coordinated refresh.
struct AuthorizedAPIClient: Sendable {
    let client: APIClient
    let session: SessionCoordinator
    let refresher: any SessionRefreshing

    func execute<Response: Decodable & Sendable>(_ endpoint: APIEndpoint, as type: Response.Type) async throws -> Response {
        let token = try await usableAccessToken()
        do {
            return try await client.execute(endpoint, accessToken: token, as: type)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError where error.kind == .authentication {
            let refreshedToken = try await session.refresh(rejectedAccessToken: token, using: refresher)
            return try await client.execute(endpoint, accessToken: refreshedToken, as: type)
        }
    }

    func executeVoid(_ endpoint: APIEndpoint) async throws {
        let token = try await usableAccessToken()
        do {
            try await client.executeVoid(endpoint, accessToken: token)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as APIError where error.kind == .authentication {
            let refreshedToken = try await session.refresh(rejectedAccessToken: token, using: refresher)
            try await client.executeVoid(endpoint, accessToken: refreshedToken)
        }
    }

    private func usableAccessToken() async throws -> String {
        if let token = await session.currentAccessToken() { return token }
        return try await session.refresh(rejectedAccessToken: nil, using: refresher)
    }
}
