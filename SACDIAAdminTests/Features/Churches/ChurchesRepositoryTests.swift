import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de iglesias")
struct ChurchesRepositoryTests {
    @Test func decodesChurchAndDistrictEnvelopes() throws {
        let churchData = Data("""
        {"status":"success","data":[{"church_id":31,"name":"Iglesia Central","districlub_type_id":21,"active":true}]}
        """.utf8)
        let districtData = Data("""
        {"status":"success","data":[{"districlub_type_id":21,"name":"Distrito Norte","active":true}]}
        """.utf8)

        let churches = try JSONDecoder().decode(
            APIEnvelope<[ChurchDTO]>.self,
            from: churchData
        )
        let districts = try JSONDecoder().decode(
            APIEnvelope<[ChurchDistrictOptionDTO]>.self,
            from: districtData
        )

        #expect(Church(dto: churches.data[0]).districtID == 21)
        #expect(
            ChurchDistrictOption(dto: districts.data[0]).name
                == "Distrito Norte"
        )
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: ChurchesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableChurchesRepository()
                .listChurches(filters: ChurchListFilters())
        }
    }
}
