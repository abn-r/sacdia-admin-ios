import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de medicamentos")
struct MedicinesRepositoryTests {
    @Test func decodesIntDescriptionTimestampsAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"medicine_id":7,"name":"Ibuprofeno","description":null,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Ibuprofen","description":"Medicamento traducido"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[MedicineDTO]>.self, from: data)
        let medicine = Medicine(dto: envelope.data[0])

        #expect(medicine.id == 7)
        #expect(medicine.description == nil)
        #expect(medicine.translations.first?.locale == "en")
        #expect(medicine.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: MedicinesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableMedicinesRepository().listMedicines()
        }
    }
}
