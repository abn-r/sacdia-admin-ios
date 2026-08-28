import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de enfermedades")
struct DiseasesRepositoryTests {
    @Test func decodesIntDescriptionTimestampsAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"disease_id":7,"name":"Asma","description":null,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Asthma","description":"Enfermedad traducida"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[DiseaseDTO]>.self, from: data)
        let disease = Disease(dto: envelope.data[0])

        #expect(disease.id == 7)
        #expect(disease.description == nil)
        #expect(disease.translations.first?.locale == "en")
        #expect(disease.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: DiseasesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableDiseasesRepository().listDiseases()
        }
    }
}
