import Foundation

protocol ChurchesRepository: Sendable {
    func listChurches(
        filters: ChurchListFilters
    ) async throws -> [Church]
    func listDistrictOptions() async throws -> [ChurchDistrictOption]
    func createChurch(_ draft: ChurchDraft) async throws -> Church
    func updateChurch(
        id: Church.ID,
        draft: ChurchDraft
    ) async throws -> Church
    func deactivateChurch(id: Church.ID) async throws -> Church
}

enum ChurchesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableChurchesRepository: ChurchesRepository {
    func listChurches(
        filters: ChurchListFilters
    ) async throws -> [Church] {
        throw ChurchesBoundaryError.administrativeSessionUnavailable
    }

    func listDistrictOptions() async throws -> [ChurchDistrictOption] {
        throw ChurchesBoundaryError.administrativeSessionUnavailable
    }

    func createChurch(
        _ draft: ChurchDraft
    ) async throws -> Church {
        throw ChurchesBoundaryError.administrativeSessionUnavailable
    }

    func updateChurch(
        id: Church.ID,
        draft: ChurchDraft
    ) async throws -> Church {
        throw ChurchesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateChurch(
        id: Church.ID
    ) async throws -> Church {
        throw ChurchesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPChurchesRepository: ChurchesRepository {
    private let client: APIClient
    private let tokenProvider: any AdminAccessTokenProviding
    private let authorizedClient: AuthorizedAPIClient?

    init(
        client: APIClient,
        tokenProvider: any AdminAccessTokenProviding
    ) {
        self.client = client
        self.tokenProvider = tokenProvider
        authorizedClient = nil
    }

    init(authorizedClient: AuthorizedAPIClient) {
        client = authorizedClient.client
        tokenProvider = authorizedClient.session
        self.authorizedClient = authorizedClient
    }

    func listChurches(
        filters: ChurchListFilters
    ) async throws -> [Church] {
        let envelope: APIEnvelope<[ChurchDTO]> = try await execute(
            ChurchesEndpoint.list(filters: filters),
            as: APIEnvelope<[ChurchDTO]>.self
        )
        return envelope.data.map(Church.init(dto:))
    }

    func listDistrictOptions() async throws -> [ChurchDistrictOption] {
        let envelope: APIEnvelope<[ChurchDistrictOptionDTO]> =
            try await execute(
                ChurchesEndpoint.districts,
                as: APIEnvelope<[ChurchDistrictOptionDTO]>.self
            )
        return envelope.data.map(ChurchDistrictOption.init(dto:))
    }

    func createChurch(
        _ draft: ChurchDraft
    ) async throws -> Church {
        let envelope: APIEnvelope<ChurchDTO> = try await execute(
            try ChurchesEndpoint.create(draft),
            as: APIEnvelope<ChurchDTO>.self
        )
        return Church(dto: envelope.data)
    }

    func updateChurch(
        id: Church.ID,
        draft: ChurchDraft
    ) async throws -> Church {
        let envelope: APIEnvelope<ChurchDTO> = try await execute(
            try ChurchesEndpoint.update(id: id, draft: draft),
            as: APIEnvelope<ChurchDTO>.self
        )
        return Church(dto: envelope.data)
    }

    func deactivateChurch(
        id: Church.ID
    ) async throws -> Church {
        let envelope: APIEnvelope<ChurchDTO> = try await execute(
            ChurchesEndpoint.deactivate(id: id),
            as: APIEnvelope<ChurchDTO>.self
        )
        return Church(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw ChurchesBoundaryError.administrativeSessionUnavailable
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
