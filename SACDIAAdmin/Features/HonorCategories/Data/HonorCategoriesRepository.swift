import Foundation

protocol HonorCategoriesRepository: Sendable {
    func listHonorCategories(page: Int, limit: Int, search: String?) async throws -> HonorCategoryPage
    func honorCategory(id: HonorCategory.ID) async throws -> HonorCategory
    func createHonorCategory(_ draft: HonorCategoryDraft) async throws -> HonorCategory
    func updateHonorCategory(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) async throws -> HonorCategory
    func deactivateHonorCategory(id: HonorCategory.ID) async throws -> HonorCategory
}

enum HonorCategoriesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableHonorCategoriesRepository: HonorCategoriesRepository {
    func listHonorCategories(page: Int, limit: Int, search: String?) async throws -> HonorCategoryPage {
        throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func honorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func createHonorCategory(_ draft: HonorCategoryDraft) async throws -> HonorCategory {
        throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func updateHonorCategory(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) async throws -> HonorCategory {
        throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
    }

    func deactivateHonorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
    }
}

struct HTTPHonorCategoriesRepository: HonorCategoriesRepository {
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

    func listHonorCategories(page: Int, limit: Int, search: String?) async throws -> HonorCategoryPage {
        let envelope: APIEnvelope<HonorCategoryPageDTO> = try await execute(
            HonorCategoriesEndpoint.list(page: page, limit: limit, search: search),
            as: APIEnvelope<HonorCategoryPageDTO>.self
        )
        return HonorCategoryPage(dto: envelope.data)
    }

    func honorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        let envelope: APIEnvelope<HonorCategoryDTO> = try await execute(
            HonorCategoriesEndpoint.detail(id: id),
            as: APIEnvelope<HonorCategoryDTO>.self
        )
        return HonorCategory(dto: envelope.data)
    }

    func createHonorCategory(_ draft: HonorCategoryDraft) async throws -> HonorCategory {
        let envelope: APIEnvelope<HonorCategoryDTO> = try await execute(
            try HonorCategoriesEndpoint.create(draft),
            as: APIEnvelope<HonorCategoryDTO>.self
        )
        return HonorCategory(dto: envelope.data)
    }

    func updateHonorCategory(
        id: HonorCategory.ID,
        draft: HonorCategoryDraft,
        original: HonorCategoryDraft
    ) async throws -> HonorCategory {
        let envelope: APIEnvelope<HonorCategoryDTO> = try await execute(
            try HonorCategoriesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<HonorCategoryDTO>.self
        )
        return HonorCategory(dto: envelope.data)
    }

    func deactivateHonorCategory(id: HonorCategory.ID) async throws -> HonorCategory {
        let envelope: APIEnvelope<HonorCategoryDTO> = try await execute(
            HonorCategoriesEndpoint.deactivate(id: id),
            as: APIEnvelope<HonorCategoryDTO>.self
        )
        return HonorCategory(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw HonorCategoriesBoundaryError.administrativeSessionUnavailable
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
