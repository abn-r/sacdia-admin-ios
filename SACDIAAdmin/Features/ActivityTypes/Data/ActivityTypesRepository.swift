import Foundation

protocol ActivityTypesRepository: Sendable {
    func listActivityTypes() async throws -> [ActivityType]
    func createActivityType(_ draft: ActivityTypeDraft) async throws -> ActivityType
    func updateActivityType(
        id: ActivityType.ID,
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) async throws -> ActivityType
    func deactivateActivityType(id: ActivityType.ID) async throws -> ActivityType
}

enum ActivityTypesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableActivityTypesRepository: ActivityTypesRepository {
    func listActivityTypes() async throws -> [ActivityType] {
        throw ActivityTypesBoundaryError.administrativeSessionUnavailable
    }

    func createActivityType(_ draft: ActivityTypeDraft) async throws -> ActivityType {
        throw ActivityTypesBoundaryError.administrativeSessionUnavailable
    }

    func updateActivityType(
        id: ActivityType.ID,
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) async throws -> ActivityType {
        throw ActivityTypesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateActivityType(id: ActivityType.ID) async throws -> ActivityType {
        throw ActivityTypesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPActivityTypesRepository: ActivityTypesRepository {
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

    func listActivityTypes() async throws -> [ActivityType] {
        let envelope: APIEnvelope<[ActivityTypeDTO]> = try await execute(
            ActivityTypesEndpoint.list,
            as: APIEnvelope<[ActivityTypeDTO]>.self
        )
        return envelope.data.map(ActivityType.init(dto:))
    }

    func createActivityType(_ draft: ActivityTypeDraft) async throws -> ActivityType {
        let envelope: APIEnvelope<ActivityTypeDTO> = try await execute(
            try ActivityTypesEndpoint.create(draft),
            as: APIEnvelope<ActivityTypeDTO>.self
        )
        return ActivityType(dto: envelope.data)
    }

    func updateActivityType(
        id: ActivityType.ID,
        draft: ActivityTypeDraft,
        original: ActivityTypeDraft
    ) async throws -> ActivityType {
        let envelope: APIEnvelope<ActivityTypeDTO> = try await execute(
            try ActivityTypesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<ActivityTypeDTO>.self
        )
        return ActivityType(dto: envelope.data)
    }

    func deactivateActivityType(id: ActivityType.ID) async throws -> ActivityType {
        let envelope: APIEnvelope<ActivityTypeDTO> = try await execute(
            ActivityTypesEndpoint.deactivate(id: id),
            as: APIEnvelope<ActivityTypeDTO>.self
        )
        return ActivityType(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw ActivityTypesBoundaryError.administrativeSessionUnavailable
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
