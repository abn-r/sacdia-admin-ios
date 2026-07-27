import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de uniones")
struct UnionsRepositoryTests {
    @Test func decodesUnionAndParentCatalogEnvelopes() throws {
        let unionData = Data("""
        {"status":"success","data":[{"union_id":7,"name":"Unión Mexicana","abbreviation":"UMN","country_id":1,"division_id":2,"active":true}]}
        """.utf8)
        let countryData = Data("""
        {"status":"success","data":[{"country_id":1,"name":"México","active":true}]}
        """.utf8)
        let divisionData = Data("""
        {"status":"success","data":[{"division_id":2,"name":"División Interamericana","abbreviation":"DIA","active":true}]}
        """.utf8)

        let unions = try JSONDecoder().decode(
            APIEnvelope<[UnionDTO]>.self,
            from: unionData
        )
        let countries = try JSONDecoder().decode(
            APIEnvelope<[UnionCountryOptionDTO]>.self,
            from: countryData
        )
        let divisions = try JSONDecoder().decode(
            APIEnvelope<[UnionDivisionOptionDTO]>.self,
            from: divisionData
        )

        #expect(Union(dto: unions.data[0]).countryID == 1)
        #expect(UnionCountryOption(dto: countries.data[0]).name == "México")
        #expect(UnionDivisionOption(dto: divisions.data[0]).abbreviation == "DIA")
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(throws: UnionsBoundaryError.administrativeSessionUnavailable) {
            _ = try await UnavailableUnionsRepository().listUnions(
                filters: UnionListFilters()
            )
        }
    }
}
