import Foundation
import Testing
@testable import SACDIAAdmin

@Suite("Contrato publicado de categorías de honores")
struct HonorCategoriesRepositoryTests {
    @Test func decodesPaginationAndHonorUsageCount() throws {
        let data = Data("""
        {"status":"success","data":{"items":[{"honor_category_id":7,"name":"Naturaleza","description":"Aire libre","icon":5,"active":true,"_count":{"honors":12}}],"total":31,"page":2,"limit":20}}
        """.utf8)
        let envelope = try JSONDecoder().decode(APIEnvelope<HonorCategoryPageDTO>.self, from: data)
        let page = HonorCategoryPage(dto: envelope.data)

        #expect(page.items.first?.id == 7)
        #expect(page.items.first?.honorsCount == 12)
        #expect(page.total == 31)
        #expect(page.page == 2)
        #expect(page.limit == 20)
    }

    @Test func unavailableBoundaryDoesNotPretendAnAdminSessionExists() async {
        await #expect(throws: HonorCategoriesBoundaryError.administrativeSessionUnavailable) {
            _ = try await UnavailableHonorCategoriesRepository().listHonorCategories(
                page: 1,
                limit: 20,
                search: nil
            )
        }
    }
}
