import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de categorías de inventario")
struct InventoryCategoriesRepositoryTests {
    @Test func decodesIntIdentityIconActiveAndNameOnlyTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"inventory_category_id":7,"name":"Equipamiento","icon":5,"active":false,"created_at":"2026-01-01T00:00:00Z","modified_at":"2026-01-02T00:00:00Z","translations":[{"locale":"en","name":"Equipment"}]}]}
        """.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(APIEnvelope<[InventoryCategoryDTO]>.self, from: data)
        let category = InventoryCategory(dto: envelope.data[0])

        #expect(category.id == 7)
        #expect(category.icon == 5)
        #expect(!category.isActive)
        #expect(category.translations.first?.locale == "en")
        #expect(category.createdAt != nil)
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: InventoryCategoriesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableInventoryCategoriesRepository().listInventoryCategories()
        }
    }
}

extension InventoryCategoriesRepositoryTests {
    @Test func decodesNullIconAndMissingTranslationsWithSafeDefaults() throws {
        let data = Data("""
        {"status":"success","data":[{"inventory_category_id":8,"name":"Papelería","icon":null,"active":true}]}
        """.utf8)
        let envelope = try JSONDecoder().decode(APIEnvelope<[InventoryCategoryDTO]>.self, from: data)
        let category = InventoryCategory(dto: envelope.data[0])

        #expect(category.icon == 0)
        #expect(category.translations.isEmpty)
    }
}
