import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de tipos de club")
struct ClubTypesRepositoryTests {
    @Test func decodesClubTypeEnvelope() throws {
        let data = Data("""
        {"status":"success","data":[{"club_type_id":7,"name":"Conquistadores","active":true}]}
        """.utf8)
        let envelope = try JSONDecoder().decode(
            APIEnvelope<[ClubTypeDTO]>.self,
            from: data
        )

        #expect(ClubType(dto: envelope.data[0]).id == 7)
        #expect(ClubType(dto: envelope.data[0]).name == "Conquistadores")
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: ClubTypesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableClubTypesRepository().listClubTypes()
        }
    }
}
