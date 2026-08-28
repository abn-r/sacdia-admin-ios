import Foundation

protocol DiseasesRepository: Sendable {
    func listDiseases() async throws -> [Disease]
    func createDisease(_ draft: DiseaseDraft) async throws -> Disease
    func updateDisease(
        id: Disease.ID,
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) async throws -> Disease
    func deactivateDisease(id: Disease.ID) async throws -> Disease
}

enum DiseasesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableDiseasesRepository: DiseasesRepository {
    func listDiseases() async throws -> [Disease] {
        throw DiseasesBoundaryError.administrativeSessionUnavailable
    }

    func createDisease(_ draft: DiseaseDraft) async throws -> Disease {
        throw DiseasesBoundaryError.administrativeSessionUnavailable
    }

    func updateDisease(
        id: Disease.ID,
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) async throws -> Disease {
        throw DiseasesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateDisease(id: Disease.ID) async throws -> Disease {
        throw DiseasesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPDiseasesRepository: DiseasesRepository {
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

    func listDiseases() async throws -> [Disease] {
        let envelope: APIEnvelope<[DiseaseDTO]> = try await execute(
            DiseasesEndpoint.list,
            as: APIEnvelope<[DiseaseDTO]>.self
        )
        return envelope.data.map(Disease.init(dto:))
    }

    func createDisease(_ draft: DiseaseDraft) async throws -> Disease {
        let envelope: APIEnvelope<DiseaseDTO> = try await execute(
            try DiseasesEndpoint.create(draft),
            as: APIEnvelope<DiseaseDTO>.self
        )
        return Disease(dto: envelope.data)
    }

    func updateDisease(
        id: Disease.ID,
        draft: DiseaseDraft,
        original: DiseaseDraft
    ) async throws -> Disease {
        let envelope: APIEnvelope<DiseaseDTO> = try await execute(
            try DiseasesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<DiseaseDTO>.self
        )
        return Disease(dto: envelope.data)
    }

    func deactivateDisease(id: Disease.ID) async throws -> Disease {
        let envelope: APIEnvelope<DiseaseDTO> = try await execute(
            DiseasesEndpoint.deactivate(id: id),
            as: APIEnvelope<DiseaseDTO>.self
        )
        return Disease(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw DiseasesBoundaryError.administrativeSessionUnavailable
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
