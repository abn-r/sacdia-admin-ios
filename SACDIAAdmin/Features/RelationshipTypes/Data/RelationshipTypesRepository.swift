import Foundation

protocol RelationshipTypesRepository: Sendable {
    func listRelationshipTypes() async throws -> [RelationshipType]
    func createRelationshipType(_ draft: RelationshipTypeDraft) async throws -> RelationshipType
    func updateRelationshipType(
        id: RelationshipType.ID,
        draft: RelationshipTypeDraft,
        original: RelationshipTypeDraft
    ) async throws -> RelationshipType
    func deactivateRelationshipType(id: RelationshipType.ID) async throws -> RelationshipType
}

enum RelationshipTypesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableRelationshipTypesRepository: RelationshipTypesRepository {
    func listRelationshipTypes() async throws -> [RelationshipType] {
        throw RelationshipTypesBoundaryError.administrativeSessionUnavailable
    }

    func createRelationshipType(_ draft: RelationshipTypeDraft) async throws -> RelationshipType {
        throw RelationshipTypesBoundaryError.administrativeSessionUnavailable
    }

    func updateRelationshipType(
        id: RelationshipType.ID,
        draft: RelationshipTypeDraft,
        original: RelationshipTypeDraft
    ) async throws -> RelationshipType {
        throw RelationshipTypesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateRelationshipType(id: RelationshipType.ID) async throws -> RelationshipType {
        throw RelationshipTypesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPRelationshipTypesRepository: RelationshipTypesRepository {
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

    func listRelationshipTypes() async throws -> [RelationshipType] {
        let envelope: APIEnvelope<[RelationshipTypeDTO]> = try await execute(
            RelationshipTypesEndpoint.list,
            as: APIEnvelope<[RelationshipTypeDTO]>.self
        )
        return envelope.data.map(RelationshipType.init(dto:))
    }

    func createRelationshipType(_ draft: RelationshipTypeDraft) async throws -> RelationshipType {
        let envelope: APIEnvelope<RelationshipTypeDTO> = try await execute(
            try RelationshipTypesEndpoint.create(draft),
            as: APIEnvelope<RelationshipTypeDTO>.self
        )
        return RelationshipType(dto: envelope.data)
    }

    func updateRelationshipType(
        id: RelationshipType.ID,
        draft: RelationshipTypeDraft,
        original: RelationshipTypeDraft
    ) async throws -> RelationshipType {
        let envelope: APIEnvelope<RelationshipTypeDTO> = try await execute(
            try RelationshipTypesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<RelationshipTypeDTO>.self
        )
        return RelationshipType(dto: envelope.data)
    }

    func deactivateRelationshipType(id: RelationshipType.ID) async throws -> RelationshipType {
        let envelope: APIEnvelope<RelationshipTypeDTO> = try await execute(
            RelationshipTypesEndpoint.deactivate(id: id),
            as: APIEnvelope<RelationshipTypeDTO>.self
        )
        return RelationshipType(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw RelationshipTypesBoundaryError.administrativeSessionUnavailable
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
