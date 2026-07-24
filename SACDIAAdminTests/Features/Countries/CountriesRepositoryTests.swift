import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de países")
struct CountriesRepositoryTests {
    @Test func decodesTheBoundedSuccessEnvelopeWithoutPagination() throws {
        let data = Data("""
        {"status":"success","data":[{"country_id":52,"name":"México","abbreviation":"MX","active":true}]}
        """.utf8)
        let envelope = try JSONDecoder().decode(APIEnvelope<[CountryDTO]>.self, from: data)
        #expect(envelope.meta == nil)
        #expect(Country(dto: envelope.data[0]) == Country(id: 52, name: "México", abbreviation: "MX", isActive: true))
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(throws: CountriesBoundaryError.administrativeSessionUnavailable) {
            _ = try await UnavailableCountriesRepository().listCountries()
        }
    }
}
