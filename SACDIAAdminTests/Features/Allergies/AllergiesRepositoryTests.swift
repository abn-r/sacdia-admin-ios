import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de alergias")
struct AllergiesRepositoryTests {
    @Test func decodesIntDescriptionTimestampsAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"allergy_id":7,"name":"Polen","description":null,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Pollen","description":"Descripción traducida"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[AllergyDTO]>.self, from: data)
        let allergy = Allergy(dto: envelope.data[0])

        #expect(allergy.id == 7)
        #expect(allergy.description == nil)
        #expect(allergy.translations.first?.locale == "en")
        #expect(allergy.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: AllergiesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableAllergiesRepository().listAllergies()
        }
    }
}
