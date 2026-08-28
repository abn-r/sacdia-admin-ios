import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de categorías financieras")
struct FinanceCategoriesRepositoryTests {
    @Test func decodesIntegerIdentityTypeIconAndTranslations() throws {
        let data = Data("""
        {"status":"success","data":[{"finance_category_id":7,"name":"Diezmos","description":null,"type":1,"icon":5,"active":false,"translations":[{"locale":"en","name":"Tithes","description":"Income"}]}]}
        """.utf8)
        let envelope = try JSONDecoder().decode(APIEnvelope<[FinanceCategoryDTO]>.self, from: data)
        let category = FinanceCategory(dto: envelope.data[0])

        #expect(category.id == 7)
        #expect(category.type == FinanceCategoryType.income.rawValue)
        #expect(category.icon == 5)
        #expect(category.description == nil)
        #expect(category.translations.first?.locale == "en")
    }

    @Test func closedBoundaryNeverPretendsAnAdminSessionExists() async {
        await #expect(
            throws: FinanceCategoriesBoundaryError.administrativeSessionUnavailable
        ) {
            _ = try await UnavailableFinanceCategoriesRepository().listFinanceCategories()
        }
    }

    @Test func decodesTheDomainModelActiveFlagFromThePublishedKey() throws {
        let data = Data("""
        {"finance_category_id":7,"name":"Diezmos","description":"Ingresos","type":1,"icon":5,"active":true,"translations":[]}
        """.utf8)
        let category = try JSONDecoder().decode(FinanceCategory.self, from: data)

        #expect(category.id == 7)
        #expect(category.isActive)
    }
}
