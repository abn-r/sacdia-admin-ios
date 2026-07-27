import Foundation

protocol DistrictsRepository: Sendable {
    func listDistricts(
        filters: DistrictListFilters
    ) async throws -> [District]
    func listLocalFieldOptions() async throws -> [DistrictLocalFieldOption]
    func createDistrict(_ draft: DistrictDraft) async throws -> District
    func updateDistrict(
        id: District.ID,
        draft: DistrictDraft
    ) async throws -> District
    func deactivateDistrict(id: District.ID) async throws -> District
}

enum DistrictsBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableDistrictsRepository: DistrictsRepository {
    func listDistricts(
        filters: DistrictListFilters
    ) async throws -> [District] {
        throw DistrictsBoundaryError.administrativeSessionUnavailable
    }

    func listLocalFieldOptions() async throws -> [DistrictLocalFieldOption] {
        throw DistrictsBoundaryError.administrativeSessionUnavailable
    }

    func createDistrict(
        _ draft: DistrictDraft
    ) async throws -> District {
        throw DistrictsBoundaryError.administrativeSessionUnavailable
    }

    func updateDistrict(
        id: District.ID,
        draft: DistrictDraft
    ) async throws -> District {
        throw DistrictsBoundaryError.administrativeSessionUnavailable
    }

    func deactivateDistrict(
        id: District.ID
    ) async throws -> District {
        throw DistrictsBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPDistrictsRepository: DistrictsRepository {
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

    func listDistricts(
        filters: DistrictListFilters
    ) async throws -> [District] {
        let envelope: APIEnvelope<[DistrictDTO]> = try await execute(
            DistrictsEndpoint.list(filters: filters),
            as: APIEnvelope<[DistrictDTO]>.self
        )
        return envelope.data.map(District.init(dto:))
    }

    func listLocalFieldOptions() async throws -> [DistrictLocalFieldOption] {
        let envelope: APIEnvelope<[DistrictLocalFieldOptionDTO]> =
            try await execute(
                DistrictsEndpoint.localFields,
                as: APIEnvelope<[DistrictLocalFieldOptionDTO]>.self
            )
        return envelope.data.map(DistrictLocalFieldOption.init(dto:))
    }

    func createDistrict(
        _ draft: DistrictDraft
    ) async throws -> District {
        let envelope: APIEnvelope<DistrictDTO> = try await execute(
            try DistrictsEndpoint.create(draft),
            as: APIEnvelope<DistrictDTO>.self
        )
        return District(dto: envelope.data)
    }

    func updateDistrict(
        id: District.ID,
        draft: DistrictDraft
    ) async throws -> District {
        let envelope: APIEnvelope<DistrictDTO> = try await execute(
            try DistrictsEndpoint.update(id: id, draft: draft),
            as: APIEnvelope<DistrictDTO>.self
        )
        return District(dto: envelope.data)
    }

    func deactivateDistrict(
        id: District.ID
    ) async throws -> District {
        let envelope: APIEnvelope<DistrictDTO> = try await execute(
            DistrictsEndpoint.deactivate(id: id),
            as: APIEnvelope<DistrictDTO>.self
        )
        return District(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw DistrictsBoundaryError.administrativeSessionUnavailable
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
