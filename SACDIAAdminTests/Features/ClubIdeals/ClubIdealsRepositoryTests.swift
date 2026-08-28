import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de ideales de club")
struct ClubIdealsRepositoryTests {
    @Test func decodesClubIdealEnvelopeWithParentAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"club_ideal_id":7,"name":"Leal","ideal":"Ser leal a Dios.","club_type_id":3,"ideal_order":2,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Loyal","ideal":"Be loyal to God."}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[ClubIdealDTO]>.self, from: data)
        let ideal = ClubIdeal(dto: envelope.data[0])

        #expect(ideal.id == 7)
        #expect(ideal.clubTypeID == 3)
        #expect(ideal.idealOrder == 2)
        #expect(ideal.translations.first?.locale == "en")
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: ClubIdealsBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableClubIdealsRepository().listClubIdeals()
        }
    }
}
