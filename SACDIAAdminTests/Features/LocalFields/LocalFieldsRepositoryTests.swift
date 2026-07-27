import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de campos locales")
struct LocalFieldsRepositoryTests {
    @Test func decodesLocalFieldAndUnionEnvelopes() throws {
        let localFieldData = Data("""
        {"status":"success","data":[{"local_field_id":12,"name":"Campo Norte","abbreviation":"CN","union_id":7,"active":true}]}
        """.utf8)
        let unionData = Data("""
        {"status":"success","data":[{"union_id":7,"name":"Unión Mexicana","abbreviation":"UMN","active":true}]}
        """.utf8)

        let localFields = try JSONDecoder().decode(
            APIEnvelope<[LocalFieldDTO]>.self,
            from: localFieldData
        )
        let unions = try JSONDecoder().decode(
            APIEnvelope<[LocalFieldUnionOptionDTO]>.self,
            from: unionData
        )

        #expect(LocalField(dto: localFields.data[0]).unionID == 7)
        #expect(
            LocalFieldUnionOption(dto: unions.data[0]).abbreviation
                == "UMN"
        )
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: LocalFieldsBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableLocalFieldsRepository()
                .listLocalFields(filters: LocalFieldListFilters())
        }
    }
}
