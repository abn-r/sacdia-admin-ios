import Foundation

protocol AllergiesRepository: Sendable {
    func listAllergies() async throws -> [Allergy]
    func createAllergy(_ draft: AllergyDraft) async throws -> Allergy
    func updateAllergy(
        id: Allergy.ID,
        draft: AllergyDraft,
        original: AllergyDraft
    ) async throws -> Allergy
    func deactivateAllergy(id: Allergy.ID) async throws -> Allergy
}

enum AllergiesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableAllergiesRepository: AllergiesRepository {
    func listAllergies() async throws -> [Allergy] {
        throw AllergiesBoundaryError.administrativeSessionUnavailable
    }

    func createAllergy(_ draft: AllergyDraft) async throws -> Allergy {
        throw AllergiesBoundaryError.administrativeSessionUnavailable
    }

    func updateAllergy(
        id: Allergy.ID,
        draft: AllergyDraft,
        original: AllergyDraft
    ) async throws -> Allergy {
        throw AllergiesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateAllergy(id: Allergy.ID) async throws -> Allergy {
        throw AllergiesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPAllergiesRepository: AllergiesRepository {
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

    func listAllergies() async throws -> [Allergy] {
        let envelope: APIEnvelope<[AllergyDTO]> = try await execute(
            AllergiesEndpoint.list,
            as: APIEnvelope<[AllergyDTO]>.self
        )
        return envelope.data.map(Allergy.init(dto:))
    }

    func createAllergy(_ draft: AllergyDraft) async throws -> Allergy {
        let envelope: APIEnvelope<AllergyDTO> = try await execute(
            try AllergiesEndpoint.create(draft),
            as: APIEnvelope<AllergyDTO>.self
        )
        return Allergy(dto: envelope.data)
    }

    func updateAllergy(
        id: Allergy.ID,
        draft: AllergyDraft,
        original: AllergyDraft
    ) async throws -> Allergy {
        let envelope: APIEnvelope<AllergyDTO> = try await execute(
            try AllergiesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<AllergyDTO>.self
        )
        return Allergy(dto: envelope.data)
    }

    func deactivateAllergy(id: Allergy.ID) async throws -> Allergy {
        let envelope: APIEnvelope<AllergyDTO> = try await execute(
            AllergiesEndpoint.deactivate(id: id),
            as: APIEnvelope<AllergyDTO>.self
        )
        return Allergy(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw AllergiesBoundaryError.administrativeSessionUnavailable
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
