import Foundation

protocol FinanceCategoriesRepository: Sendable {
    func listFinanceCategories() async throws -> [FinanceCategory]
    func createFinanceCategory(_ draft: FinanceCategoryDraft) async throws -> FinanceCategory
    func updateFinanceCategory(
        id: FinanceCategory.ID,
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) async throws -> FinanceCategory
    func deactivateFinanceCategory(id: FinanceCategory.ID) async throws -> FinanceCategory
}

enum FinanceCategoriesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableFinanceCategoriesRepository: FinanceCategoriesRepository {
    func listFinanceCategories() async throws -> [FinanceCategory] {
        throw FinanceCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func createFinanceCategory(_ draft: FinanceCategoryDraft) async throws -> FinanceCategory {
        throw FinanceCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func updateFinanceCategory(
        id: FinanceCategory.ID,
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) async throws -> FinanceCategory {
        throw FinanceCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateFinanceCategory(id: FinanceCategory.ID) async throws -> FinanceCategory {
        throw FinanceCategoriesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPFinanceCategoriesRepository: FinanceCategoriesRepository {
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

    func listFinanceCategories() async throws -> [FinanceCategory] {
        let envelope: APIEnvelope<[FinanceCategoryDTO]> = try await execute(
            FinanceCategoriesEndpoint.list,
            as: APIEnvelope<[FinanceCategoryDTO]>.self
        )
        return envelope.data.map(FinanceCategory.init(dto:))
    }

    func createFinanceCategory(_ draft: FinanceCategoryDraft) async throws -> FinanceCategory {
        let envelope: APIEnvelope<FinanceCategoryDTO> = try await execute(
            try FinanceCategoriesEndpoint.create(draft),
            as: APIEnvelope<FinanceCategoryDTO>.self
        )
        return FinanceCategory(dto: envelope.data)
    }

    func updateFinanceCategory(
        id: FinanceCategory.ID,
        draft: FinanceCategoryDraft,
        original: FinanceCategoryDraft
    ) async throws -> FinanceCategory {
        let envelope: APIEnvelope<FinanceCategoryDTO> = try await execute(
            try FinanceCategoriesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<FinanceCategoryDTO>.self
        )
        return FinanceCategory(dto: envelope.data)
    }

    func deactivateFinanceCategory(id: FinanceCategory.ID) async throws -> FinanceCategory {
        let envelope: APIEnvelope<FinanceCategoryDTO> = try await execute(
            FinanceCategoriesEndpoint.deactivate(id: id),
            as: APIEnvelope<FinanceCategoryDTO>.self
        )
        return FinanceCategory(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw FinanceCategoriesBoundaryError.administrativeSessionUnavailable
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
