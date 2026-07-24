import Foundation

protocol AdminAccessTokenProviding: Sendable {
    func accessToken() async -> String?
}

extension SessionCoordinator: AdminAccessTokenProviding {
    func accessToken() async -> String? {
        currentAccessToken()
    }
}

protocol CountriesRepository: Sendable {
    func listCountries() async throws -> [Country]
    func createCountry(_ draft: CountryDraft) async throws -> Country
    func updateCountry(id: Country.ID, draft: CountryDraft) async throws -> Country
    func deactivateCountry(id: Country.ID) async throws -> Country
}

enum CountriesBoundaryError: Error, Sendable, Equatable {
    case administrativeSessionUnavailable
}

struct UnavailableCountriesRepository: CountriesRepository {
    func listCountries() async throws -> [Country] { throw CountriesBoundaryError.administrativeSessionUnavailable }
    func createCountry(_ draft: CountryDraft) async throws -> Country { throw CountriesBoundaryError.administrativeSessionUnavailable }
    func updateCountry(id: Country.ID, draft: CountryDraft) async throws -> Country { throw CountriesBoundaryError.administrativeSessionUnavailable }
    func deactivateCountry(id: Country.ID) async throws -> Country { throw CountriesBoundaryError.administrativeSessionUnavailable }
}

/// Transport bound to the published geography controller. It is intentionally not composed by AppContainer:
/// the iOS admin authentication contract is not published, so a live bearer token must not be fabricated.
struct HTTPCountriesRepository: CountriesRepository {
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

    func listCountries() async throws -> [Country] {
        let envelope: APIEnvelope<[CountryDTO]> = try await execute(CountriesEndpoint.list, as: APIEnvelope<[CountryDTO]>.self)
        return envelope.data.map(Country.init(dto:))
    }

    func createCountry(_ draft: CountryDraft) async throws -> Country {
        let envelope: APIEnvelope<CountryDTO> = try await execute(try CountriesEndpoint.create(draft), as: APIEnvelope<CountryDTO>.self)
        return Country(dto: envelope.data)
    }

    func updateCountry(id: Country.ID, draft: CountryDraft) async throws -> Country {
        let envelope: APIEnvelope<CountryDTO> = try await execute(try CountriesEndpoint.update(id: id, draft: draft), as: APIEnvelope<CountryDTO>.self)
        return Country(dto: envelope.data)
    }

    func deactivateCountry(id: Country.ID) async throws -> Country {
        let envelope: APIEnvelope<CountryDTO> = try await execute(CountriesEndpoint.deactivate(id: id), as: APIEnvelope<CountryDTO>.self)
        return Country(dto: envelope.data)
    }

    private func requiredToken() async throws -> String {
        guard let token = await tokenProvider.accessToken(), !token.isEmpty else {
            throw CountriesBoundaryError.administrativeSessionUnavailable
        }
        return token
    }

    private func execute<Response: Decodable & Sendable>(_ endpoint: APIEndpoint, as type: Response.Type) async throws -> Response {
        if let authorizedClient { return try await authorizedClient.execute(endpoint, as: type) }
        return try await client.execute(endpoint, accessToken: try await requiredToken(), as: type)
    }
}
