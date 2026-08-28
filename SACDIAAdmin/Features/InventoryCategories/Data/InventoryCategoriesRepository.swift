import Foundation

protocol InventoryCategoriesRepository: Sendable {
    func listInventoryCategories() async throws -> [InventoryCategory]
    func createInventoryCategory(_ draft: InventoryCategoryDraft) async throws -> InventoryCategory
    func updateInventoryCategory(
        id: InventoryCategory.ID,
        draft: InventoryCategoryDraft,
        original: InventoryCategoryDraft
    ) async throws -> InventoryCategory
    func deactivateInventoryCategory(id: InventoryCategory.ID) async throws -> InventoryCategory
}

enum InventoryCategoriesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableInventoryCategoriesRepository: InventoryCategoriesRepository {
    func listInventoryCategories() async throws -> [InventoryCategory] { throw InventoryCategoriesBoundaryError.administrativeSessionUnavailable }
    func createInventoryCategory(_ draft: InventoryCategoryDraft) async throws -> InventoryCategory { throw InventoryCategoriesBoundaryError.administrativeSessionUnavailable }
    func updateInventoryCategory(id: InventoryCategory.ID, draft: InventoryCategoryDraft, original: InventoryCategoryDraft) async throws -> InventoryCategory { throw InventoryCategoriesBoundaryError.administrativeSessionUnavailable }
    func deactivateInventoryCategory(id: InventoryCategory.ID) async throws -> InventoryCategory { throw InventoryCategoriesBoundaryError.administrativeSessionUnavailable }
}

struct HTTPInventoryCategoriesRepository: InventoryCategoriesRepository {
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

    func listInventoryCategories() async throws -> [InventoryCategory] {
        let envelope: APIEnvelope<[InventoryCategoryDTO]> = try await execute(
            InventoryCategoriesEndpoint.list, as: APIEnvelope<[InventoryCategoryDTO]>.self
        )
        return envelope.data.map(InventoryCategory.init(dto:))
    }

    func createInventoryCategory(_ draft: InventoryCategoryDraft) async throws -> InventoryCategory {
        let envelope: APIEnvelope<InventoryCategoryDTO> = try await execute(
            try InventoryCategoriesEndpoint.create(draft), as: APIEnvelope<InventoryCategoryDTO>.self
        )
        return InventoryCategory(dto: envelope.data)
    }

    func updateInventoryCategory(id: InventoryCategory.ID, draft: InventoryCategoryDraft, original: InventoryCategoryDraft) async throws -> InventoryCategory {
        let envelope: APIEnvelope<InventoryCategoryDTO> = try await execute(
            try InventoryCategoriesEndpoint.update(id: id, draft: draft, original: original),
            as: APIEnvelope<InventoryCategoryDTO>.self
        )
        return InventoryCategory(dto: envelope.data)
    }

    func deactivateInventoryCategory(id: InventoryCategory.ID) async throws -> InventoryCategory {
        let envelope: APIEnvelope<InventoryCategoryDTO> = try await execute(
            InventoryCategoriesEndpoint.deactivate(id: id), as: APIEnvelope<InventoryCategoryDTO>.self
        )
        return InventoryCategory(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw InventoryCategoriesBoundaryError.administrativeSessionUnavailable
        }
        return token
    }

    private func execute<Response: Decodable & Sendable>(_ endpoint: APIEndpoint, as type: Response.Type) async throws -> Response {
        if let authorizedClient { return try await authorizedClient.execute(endpoint, as: type) }
        return try await client.execute(endpoint, accessToken: try await requiredToken(), as: type)
    }
}
