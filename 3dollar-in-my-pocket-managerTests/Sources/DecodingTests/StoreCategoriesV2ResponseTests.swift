import XCTest

@testable import _dollar_in_my_pocket_manager

final class StoreCategoriesV2ResponseTests: XCTestCase {
    func test_TH1675_TC2_v2카테고리응답은_StoreFoodCategoryResponse목록으로_26개디코딩된다() throws {
        let response = try FixtureLoader.decode(
            ApiResponse<[StoreFoodCategoryResponse]>.self,
            from: "StoreCategoriesV2Response"
        )

        let categories = try XCTUnwrap(response.data)
        XCTAssertEqual(categories.count, 26)
        XCTAssertEqual(categories.first?.categoryId, "HODU_GWAJA")
        XCTAssertEqual(categories.first?.name, "호두과자")
        XCTAssertFalse(categories.contains { $0.imageUrl.isEmpty })
    }
}
