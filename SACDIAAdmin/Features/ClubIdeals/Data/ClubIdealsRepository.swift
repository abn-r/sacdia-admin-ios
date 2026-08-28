import Foundation

protocol ClubIdealsRepository: Sendable {
    func listClubIdeals() async throws -> [ClubIdeal]
    func createClubIdeal(_ draft: ClubIdealDraft) async throws -> ClubIdeal
    func updateClubIdeal(
        id: ClubIdeal.ID,
        draft: ClubIdealDraft,
        original: ClubIdealDraft
    ) async throws -> ClubIdeal
    func deactivateClubIdeal(id: ClubIdeal.ID) async throws -> ClubIdeal
}

enum ClubIdealsBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableClubIdealsRepository: ClubIdealsRepository {
    func listClubIdeals() async throws -> [ClubIdeal] {
        throw ClubIdealsBoundaryError.administrativeSessionUnavailable
    }

    func createClubIdeal(_ draft: ClubIdealDraft) async throws -> ClubIdeal {
        throw ClubIdealsBoundaryError.administrativeSessionUnavailable
    }

    func updateClubIdeal(
        id: ClubIdeal.ID,
        draft: ClubIdealDraft,
        original: ClubIdealDraft
    ) async throws -> ClubIdeal {
        throw ClubIdealsBoundaryError.administrativeSessionUnavailable
    }

    func deactivateClubIdeal(id: ClubIdeal.ID) async throws -> ClubIdeal {
        throw ClubIdealsBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPClubIdealsRepository: ClubIdealsRepository {
    private let client: APIClient
    private let tokenProvider: any AdminAccessTokenProviding
    private let authorizedClient: AuthorizedAPIClient?

    init(client: APIClient, tokenProvider: any AdminAccessTokenProviding) {
        self.client = client
        self.tokenProvider = tokenProvider
        authorizedClient = nil
    }

    init(authorizedClient: AuthorizedAPIClient) {
        client = authorizedClient.client
        tokenProvider = authorizedClient.session
        self.authorizedClient = authorizedClient
    }

    func listClubIdeals() async throws -> [ClubIdeal] {
        let envelope: APIEnvelope<[ClubIdealDTO]> = try await execute(
            ClubIdealsEndpoint.list,
            as: APIEnvelope<[ClubIdealDTO]>.self
        )
        return envelope.data.map(ClubIdeal.init(dto:))
    }

    func createClubIdeal(_ draft: ClubIdealDraft) async throws -> ClubIdeal {
        let envelope: APIEnvelope<ClubIdealDTO> = try await execute(
            try ClubIdealsEndpoint.create(draft),
            as: APIEnvelope<ClubIdealDTO>.self
        )
        return ClubIdeal(dto: envelope.data)
    }

    func updateClubIdeal(
        id: ClubIdeal.ID,
        draft: ClubIdealDraft,
        original: ClubIdealDraft
    ) async throws -> ClubIdeal {
        let envelope: APIEnvelope<ClubIdealDTO> = try await execute(
            try ClubIdealsEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<ClubIdealDTO>.self
        )
        return ClubIdeal(dto: envelope.data)
    }

    func deactivateClubIdeal(id: ClubIdeal.ID) async throws -> ClubIdeal {
        let envelope: APIEnvelope<ClubIdealDTO> = try await execute(
            ClubIdealsEndpoint.deactivate(id: id),
            as: APIEnvelope<ClubIdealDTO>.self
        )
        return ClubIdeal(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw ClubIdealsBoundaryError.administrativeSessionUnavailable
        }
        return token
    }

    private func execute<Response: Decodable & Sendable>(
        _ endpoint: APIEndpoint,
        as type: Response.Type
    ) async throws -> Response {
        if let authorizedClient {
            return try await authorizedClient.execute(endpoint, as: type)
        }
        return try await client.execute(
            endpoint,
            accessToken: try await requiredToken(),
            as: type
        )
    }
}
