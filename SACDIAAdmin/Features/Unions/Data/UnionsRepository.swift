import Foundation

protocol UnionsRepository: Sendable {
    func listUnions(filters: UnionListFilters) async throws -> [Union]
    func listCountryOptions() async throws -> [UnionCountryOption]
    func listDivisionOptions() async throws -> [UnionDivisionOption]
    func createUnion(_ draft: UnionDraft) async throws -> Union
    func updateUnion(id: Union.ID, draft: UnionDraft) async throws -> Union
    func deactivateUnion(id: Union.ID) async throws -> Union
}

enum UnionsBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableUnionsRepository: UnionsRepository {
    func listUnions(filters: UnionListFilters) async throws -> [Union] {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }

    func listCountryOptions() async throws -> [UnionCountryOption] {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }

    func listDivisionOptions() async throws -> [UnionDivisionOption] {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }

    func createUnion(_ draft: UnionDraft) async throws -> Union {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }

    func updateUnion(id: Union.ID, draft: UnionDraft) async throws -> Union {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }

    func deactivateUnion(id: Union.ID) async throws -> Union {
        throw UnionsBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPUnionsRepository: UnionsRepository {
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

    func listUnions(filters: UnionListFilters) async throws -> [Union] {
        let envelope: APIEnvelope<[UnionDTO]> = try await execute(
            UnionsEndpoint.list(filters: filters),
            as: APIEnvelope<[UnionDTO]>.self
        )
        return envelope.data.map(Union.init(dto:))
    }

    func listCountryOptions() async throws -> [UnionCountryOption] {
        let envelope: APIEnvelope<[UnionCountryOptionDTO]> = try await execute(
            UnionsEndpoint.countries,
            as: APIEnvelope<[UnionCountryOptionDTO]>.self
        )
        return envelope.data.map(UnionCountryOption.init(dto:))
    }

    func listDivisionOptions() async throws -> [UnionDivisionOption] {
        let envelope: APIEnvelope<[UnionDivisionOptionDTO]> = try await execute(
            UnionsEndpoint.divisions,
            as: APIEnvelope<[UnionDivisionOptionDTO]>.self
        )
        return envelope.data.map(UnionDivisionOption.init(dto:))
    }

    func createUnion(_ draft: UnionDraft) async throws -> Union {
        let envelope: APIEnvelope<UnionDTO> = try await execute(
            try UnionsEndpoint.create(draft),
            as: APIEnvelope<UnionDTO>.self
        )
        return Union(dto: envelope.data)
    }

    func updateUnion(id: Union.ID, draft: UnionDraft) async throws -> Union {
        let envelope: APIEnvelope<UnionDTO> = try await execute(
            try UnionsEndpoint.update(id: id, draft: draft),
            as: APIEnvelope<UnionDTO>.self
        )
        return Union(dto: envelope.data)
    }

    func deactivateUnion(id: Union.ID) async throws -> Union {
        let envelope: APIEnvelope<UnionDTO> = try await execute(
            UnionsEndpoint.deactivate(id: id),
            as: APIEnvelope<UnionDTO>.self
        )
        return Union(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw UnionsBoundaryError.administrativeSessionUnavailable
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
