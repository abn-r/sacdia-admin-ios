import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de distritos")
struct DistrictsRepositoryTests {
    @Test func decodesDistrictAndLocalFieldEnvelopes() throws {
        let districtData = Data("""
        {"status":"success","data":[{"districlub_type_id":21,"name":"Distrito Norte","local_field_id":12,"active":true}]}
        """.utf8)
        let localFieldData = Data("""
        {"status":"success","data":[{"local_field_id":12,"name":"Campo Norte","active":true}]}
        """.utf8)

        let districts = try JSONDecoder().decode(
            APIEnvelope<[DistrictDTO]>.self,
            from: districtData
        )
        let localFields = try JSONDecoder().decode(
            APIEnvelope<[DistrictLocalFieldOptionDTO]>.self,
            from: localFieldData
        )

        #expect(District(dto: districts.data[0]).localFieldID == 12)
        #expect(
            DistrictLocalFieldOption(dto: localFields.data[0]).name
                == "Campo Norte"
        )
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: DistrictsBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableDistrictsRepository()
                .listDistricts(filters: DistrictListFilters())
        }
    }
}
