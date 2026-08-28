import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de tipos de relación")
struct RelationshipTypesRepositoryTests {
    @Test func decodesUUIDDescriptionTimestampsAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"relationship_type_id":"7D5BFA43-2D20-453C-9166-CC98CD6CFA3A","name":"Madre","description":null,"active":true,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Mother","description":"Parent relationship"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[RelationshipTypeDTO]>.self, from: data)
        let relationshipType = RelationshipType(dto: envelope.data[0])

        #expect(relationshipType.id == "7D5BFA43-2D20-453C-9166-CC98CD6CFA3A")
        #expect(relationshipType.description == nil)
        #expect(relationshipType.translations.first?.locale == "en")
        #expect(relationshipType.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: RelationshipTypesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableRelationshipTypesRepository().listRelationshipTypes()
        }
    }
}
