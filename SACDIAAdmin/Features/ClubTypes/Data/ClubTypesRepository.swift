import Foundation

protocol ClubTypesRepository: Sendable {
    func listClubTypes() async throws -> [ClubType]
    func createClubType(_ draft: ClubTypeDraft) async throws -> ClubType
    func updateClubType(id: ClubType.ID, draft: ClubTypeDraft) async throws -> ClubType
    func deactivateClubType(id: ClubType.ID) async throws -> ClubType
}

enum ClubTypesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableClubTypesRepository: ClubTypesRepository {
    func listClubTypes() async throws -> [ClubType] {
        throw ClubTypesBoundaryError.administrativeSessionUnavailable
    }

    func createClubType(_ draft: ClubTypeDraft) async throws -> ClubType {
        throw ClubTypesBoundaryError.administrativeSessionUnavailable
    }

    func updateClubType(id: ClubType.ID, draft: ClubTypeDraft) async throws -> ClubType {
        throw ClubTypesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateClubType(id: ClubType.ID) async throws -> ClubType {
        throw ClubTypesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPClubTypesRepository: ClubTypesRepository {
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

    func listClubTypes() async throws -> [ClubType] {
        let envelope: APIEnvelope<[ClubTypeDTO]> = try await execute(
            ClubTypesEndpoint.list,
            as: APIEnvelope<[ClubTypeDTO]>.self
        )
        return envelope.data.map(ClubType.init(dto:))
    }

    func createClubType(_ draft: ClubTypeDraft) async throws -> ClubType {
        let envelope: APIEnvelope<ClubTypeDTO> = try await execute(
            try ClubTypesEndpoint.create(draft),
            as: APIEnvelope<ClubTypeDTO>.self
        )
        return ClubType(dto: envelope.data)
    }

    func updateClubType(id: ClubType.ID, draft: ClubTypeDraft) async throws -> ClubType {
        let envelope: APIEnvelope<ClubTypeDTO> = try await execute(
            try ClubTypesEndpoint.update(id: id, draft: draft),
            as: APIEnvelope<ClubTypeDTO>.self
        )
        return ClubType(dto: envelope.data)
    }

    func deactivateClubType(id: ClubType.ID) async throws -> ClubType {
        let envelope: APIEnvelope<ClubTypeDTO> = try await execute(
            ClubTypesEndpoint.deactivate(id: id),
            as: APIEnvelope<ClubTypeDTO>.self
        )
        return ClubType(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw ClubTypesBoundaryError.administrativeSessionUnavailable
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
