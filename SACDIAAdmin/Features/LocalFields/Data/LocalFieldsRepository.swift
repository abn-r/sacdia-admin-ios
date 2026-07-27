import Foundation

protocol LocalFieldsRepository: Sendable {
    func listLocalFields(
        filters: LocalFieldListFilters
    ) async throws -> [LocalField]
    func listUnionOptions() async throws -> [LocalFieldUnionOption]
    func createLocalField(_ draft: LocalFieldDraft) async throws -> LocalField
    func updateLocalField(
        id: LocalField.ID,
        draft: LocalFieldDraft
    ) async throws -> LocalField
    func deactivateLocalField(id: LocalField.ID) async throws -> LocalField
}

enum LocalFieldsBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableLocalFieldsRepository: LocalFieldsRepository {
    func listLocalFields(
        filters: LocalFieldListFilters
    ) async throws -> [LocalField] {
        throw LocalFieldsBoundaryError.administrativeSessionUnavailable
    }

    func listUnionOptions() async throws -> [LocalFieldUnionOption] {
        throw LocalFieldsBoundaryError.administrativeSessionUnavailable
    }

    func createLocalField(
        _ draft: LocalFieldDraft
    ) async throws -> LocalField {
        throw LocalFieldsBoundaryError.administrativeSessionUnavailable
    }

    func updateLocalField(
        id: LocalField.ID,
        draft: LocalFieldDraft
    ) async throws -> LocalField {
        throw LocalFieldsBoundaryError.administrativeSessionUnavailable
    }

    func deactivateLocalField(
        id: LocalField.ID
    ) async throws -> LocalField {
        throw LocalFieldsBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPLocalFieldsRepository: LocalFieldsRepository {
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

    func listLocalFields(
        filters: LocalFieldListFilters
    ) async throws -> [LocalField] {
        let envelope: APIEnvelope<[LocalFieldDTO]> = try await execute(
            LocalFieldsEndpoint.list(filters: filters),
            as: APIEnvelope<[LocalFieldDTO]>.self
        )
        return envelope.data.map(LocalField.init(dto:))
    }

    func listUnionOptions() async throws -> [LocalFieldUnionOption] {
        let envelope: APIEnvelope<[LocalFieldUnionOptionDTO]> = try await execute(
            LocalFieldsEndpoint.unions,
            as: APIEnvelope<[LocalFieldUnionOptionDTO]>.self
        )
        return envelope.data.map(LocalFieldUnionOption.init(dto:))
    }

    func createLocalField(
        _ draft: LocalFieldDraft
    ) async throws -> LocalField {
        let envelope: APIEnvelope<LocalFieldDTO> = try await execute(
            try LocalFieldsEndpoint.create(draft),
            as: APIEnvelope<LocalFieldDTO>.self
        )
        return LocalField(dto: envelope.data)
    }

    func updateLocalField(
        id: LocalField.ID,
        draft: LocalFieldDraft
    ) async throws -> LocalField {
        let envelope: APIEnvelope<LocalFieldDTO> = try await execute(
            try LocalFieldsEndpoint.update(id: id, draft: draft),
            as: APIEnvelope<LocalFieldDTO>.self
        )
        return LocalField(dto: envelope.data)
    }

    func deactivateLocalField(
        id: LocalField.ID
    ) async throws -> LocalField {
        let envelope: APIEnvelope<LocalFieldDTO> = try await execute(
            LocalFieldsEndpoint.deactivate(id: id),
            as: APIEnvelope<LocalFieldDTO>.self
        )
        return LocalField(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw LocalFieldsBoundaryError.administrativeSessionUnavailable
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
