import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de tipos de evento de camporee")
struct CamporeeEventTypesRepositoryTests {
    @Test func decodesIntIDOrderAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"event_type_id":7,"code":"spiritual","name":"Espiritual","description":null,"display_order":2,"active":true,"translations":[{"locale":"en","name":"Spiritual","description":"Devotional"}]}]}
        """.utf8)
        let envelope = try JSONDecoder().decode(APIEnvelope<[CamporeeEventTypeDTO]>.self, from: data)
        let eventType = CamporeeEventType(dto: envelope.data[0])

        #expect(eventType.id == 7)
        #expect(eventType.code == "spiritual")
        #expect(eventType.displayOrder == 2)
        #expect(eventType.description == nil)
        #expect(eventType.translations.first?.locale == "en")
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(throws: CamporeeEventTypesBoundaryError.administrativeSessionUnavailable) {
            _ = try await UnavailableCamporeeEventTypesRepository().listCamporeeEventTypes()
        }
    }
}
