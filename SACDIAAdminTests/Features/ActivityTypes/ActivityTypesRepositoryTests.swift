import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de tipos de actividad")
struct ActivityTypesRepositoryTests {
    @Test func decodesIntDescriptionTimestampsAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"activity_type_id":7,"code":"CULTO","name":"Culto","description":null,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Worship","description":"Translated activity type"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[ActivityTypeDTO]>.self, from: data)
        let activityType = ActivityType(dto: envelope.data[0])

        #expect(activityType.id == 7)
        #expect(activityType.code == "CULTO")
        #expect(activityType.description == nil)
        #expect(activityType.translations.first?.locale == "en")
        #expect(activityType.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: ActivityTypesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableActivityTypesRepository().listActivityTypes()
        }
    }
}
