import Foundation

protocol CamporeeEventTypesRepository: Sendable {
    func listCamporeeEventTypes() async throws -> [CamporeeEventType]
    func createCamporeeEventType(_ draft: CamporeeEventTypeDraft) async throws -> CamporeeEventType
    func updateCamporeeEventType(
        id: CamporeeEventType.ID,
        draft: CamporeeEventTypeDraft,
        original: CamporeeEventTypeDraft
    ) async throws -> CamporeeEventType
    func deactivateCamporeeEventType(id: CamporeeEventType.ID) async throws -> CamporeeEventType
}

enum CamporeeEventTypesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableCamporeeEventTypesRepository: CamporeeEventTypesRepository {
    func listCamporeeEventTypes() async throws -> [CamporeeEventType] {
        throw CamporeeEventTypesBoundaryError.administrativeSessionUnavailable
    }

    func createCamporeeEventType(_ draft: CamporeeEventTypeDraft) async throws -> CamporeeEventType {
        throw CamporeeEventTypesBoundaryError.administrativeSessionUnavailable
    }

    func updateCamporeeEventType(
        id: CamporeeEventType.ID,
        draft: CamporeeEventTypeDraft,
        original: CamporeeEventTypeDraft
    ) async throws -> CamporeeEventType {
        throw CamporeeEventTypesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateCamporeeEventType(id: CamporeeEventType.ID) async throws -> CamporeeEventType {
        throw CamporeeEventTypesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPCamporeeEventTypesRepository: CamporeeEventTypesRepository {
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

    func listCamporeeEventTypes() async throws -> [CamporeeEventType] {
        let envelope: APIEnvelope<[CamporeeEventTypeDTO]> = try await execute(
            CamporeeEventTypesEndpoint.list,
            as: APIEnvelope<[CamporeeEventTypeDTO]>.self
        )
        return envelope.data.map(CamporeeEventType.init(dto:))
    }

    func createCamporeeEventType(_ draft: CamporeeEventTypeDraft) async throws -> CamporeeEventType {
        let envelope: APIEnvelope<CamporeeEventTypeDTO> = try await execute(
            try CamporeeEventTypesEndpoint.create(draft),
            as: APIEnvelope<CamporeeEventTypeDTO>.self
        )
        return CamporeeEventType(dto: envelope.data)
    }

    func updateCamporeeEventType(
        id: CamporeeEventType.ID,
        draft: CamporeeEventTypeDraft,
        original: CamporeeEventTypeDraft
    ) async throws -> CamporeeEventType {
        let envelope: APIEnvelope<CamporeeEventTypeDTO> = try await execute(
            try CamporeeEventTypesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<CamporeeEventTypeDTO>.self
        )
        return CamporeeEventType(dto: envelope.data)
    }

    func deactivateCamporeeEventType(id: CamporeeEventType.ID) async throws -> CamporeeEventType {
        let envelope: APIEnvelope<CamporeeEventTypeDTO> = try await execute(
            CamporeeEventTypesEndpoint.deactivate(id: id),
            as: APIEnvelope<CamporeeEventTypeDTO>.self
        )
        return CamporeeEventType(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw CamporeeEventTypesBoundaryError.administrativeSessionUnavailable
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
